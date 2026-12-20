import mongoose from 'mongoose';
import { Transaction } from '../models/Transaction.js';
import { Category } from '../models/Category.js';
import { Subcategory } from '../models/Subcategory.js';
import { PaymentType } from '../models/PaymentType.js';
import { Account } from '../models/Account.js';
import { SavingsEntry } from '../models/SavingsEntry.js';
import { Repayment } from '../models/Repayment.js';
import { RepaymentReceipt } from '../models/RepaymentReceipt.js';
import { CreditCardRepaymentAllocation } from '../models/CreditCardRepaymentAllocation.js';
import { updateAccountBalance } from './accountService.js';
import * as budgetService from './budgetService.js';
import { ApiError } from '../utils/ApiError.js';
import { calculateAccountTransactionBalances } from '../utils/accountTransactionBalances.js';
import { logger } from '../utils/logger.js';
import { buildCategoryAnalytics, resolveBudgetPeriod } from '../utils/categoryAnalytics.js';
import { allocateReservedReceipts, reverseTransferAllocations } from './repaymentService.js';

/**
 * Verify that user owns the account
 */
async function assertAccountOwnership(accountId, userId) {
  const account = await Account.findOne({
    _id: accountId,
    userId,
    isDeleted: false,
  });

  if (!account) {
    throw new ApiError(403, 'Access denied: Account not found or does not belong to you');
  }

  return account;
}

/**
 * Verify that user owns both accounts (for transfers)
 */
async function assertAccountsOwnership(fromAccountId, toAccountId, userId) {
  const accounts = await Account.find({
    _id: { $in: [fromAccountId, toAccountId] },
    userId,
    isDeleted: false,
  });

  if (accounts.length !== 2) {
    throw new ApiError(
      403,
      'Access denied: One or both accounts do not belong to you or do not exist',
    );
  }

  return accounts;
}

function assertValidCreditCardPayment(accounts, fromAccountId, toAccountId) {
  const source = accounts.find((account) => String(account._id) === String(fromAccountId));
  const destination = accounts.find((account) => String(account._id) === String(toAccountId));
  if (
    destination?.type === 'CREDIT_CARD' &&
    !['CASH', 'BANK'].includes(source?.type)
  ) {
    throw new ApiError(400, 'Credit card payments must come from a cash or bank account');
  }
}

function parseSavingsNotes(notes = '') {
  const lines = String(notes).split('\n');
  const referenceIndex = lines.findIndex((line) => line.startsWith('Reference: '));
  const reference =
    referenceIndex === -1 ? '' : lines.splice(referenceIndex, 1)[0].slice('Reference: '.length);

  return {
    note: lines.join('\n'),
    reference,
  };
}

async function syncLinkedSavingsEntry(transaction) {
  if (!transaction?._id || !['expense', 'income'].includes(transaction.type)) return;

  const { note, reference } = parseSavingsNotes(transaction.notes);
  await SavingsEntry.updateOne(
    {
      transactionId: transaction._id,
      accountId: transaction.accountId,
      isDeleted: false,
    },
    {
      $set: {
        type: transaction.type === 'expense' ? 'contribution' : 'withdrawal',
        amount: Math.abs(transaction.amount),
        effectiveDate: transaction.date,
        note,
        reference,
      },
    },
  );
}

async function removeLinkedSavingsEntry(transactionId) {
  if (!transactionId) return;

  await SavingsEntry.updateOne(
    { transactionId, isDeleted: false },
    { $set: { isDeleted: true } },
  );
}

/**
 * Verify that category belongs to the account
 */
async function assertCategoryBelongsToAccount(categoryId, accountId) {
  const category = await Category.findOne({
    _id: categoryId,
    accountId,
    isActive: true,
  });

  if (!category) {
    throw new ApiError(404, 'Category not found or is inactive');
  }

  return category;
}

/**
 * Verify that payment type belongs to the account
 */
async function assertPaymentTypeBelongsToAccount(paymentTypeId, accountId) {
  const paymentType = await PaymentType.findOne({
    _id: paymentTypeId,
    accountId,
    isActive: true,
  });

  if (!paymentType) {
    throw new ApiError(404, 'Payment type not found or is inactive');
  }

  return paymentType;
}

function getId(value) {
  return value?._id || value;
}

async function assertCreditCardPurchaseAccounts(userId, sourceAccountId, creditCardAccountId) {
  sourceAccountId = getId(sourceAccountId);
  creditCardAccountId = getId(creditCardAccountId);
  const [sourceAccount, creditCardAccount] = await Promise.all([
    assertAccountOwnership(sourceAccountId, userId),
    Account.findOne({
      _id: creditCardAccountId,
      userId,
      type: 'CREDIT_CARD',
      isDeleted: false,
    }),
  ]);

  if (!creditCardAccount) {
    throw new ApiError(404, 'CREDIT_CARD_NOT_FOUND');
  }
  if (String(sourceAccountId) === String(creditCardAccountId)) {
    throw new ApiError(400, 'A credit card cannot pay for a transaction in the same account');
  }
  if (sourceAccount.type === 'CREDIT_CARD') {
    throw new ApiError(400, 'Credit-card purchases must be recorded from a non-credit-card account');
  }

  return { sourceAccount, creditCardAccount };
}

async function getCreditCardMirrorCategories(
  sourceAccountId,
  categoryId,
  subcategoryId,
) {
  const sourceCategory = await assertCategoryBelongsToAccount(categoryId, sourceAccountId);
  if (sourceCategory.type !== 'expense') {
    throw new ApiError(400, 'Credit-card purchases must use an expense category');
  }

  if (subcategoryId) {
    await assertSubcategoryBelongsToCategory(
      subcategoryId,
      categoryId,
      sourceAccountId,
    );
  }

  return {
    categoryId: sourceCategory._id,
    subcategoryId: subcategoryId || null,
  };
}

function createCreditCardMirror(sourceTransaction, creditCardAccountId, categories) {
  return new Transaction({
    type: 'expense',
    accountId: creditCardAccountId,
    creditCardAccountId,
    amount: Math.abs(sourceTransaction.amount),
    categoryId: categories.categoryId,
    subcategoryId: categories.subcategoryId,
    date: sourceTransaction.date,
    description: sourceTransaction.description,
    tags: sourceTransaction.tags,
    attachments: sourceTransaction.attachments,
    notes: sourceTransaction.notes,
    linkedTransactionId: sourceTransaction._id,
    isCreditCardPurchaseMirror: true,
    repaymentId: sourceTransaction.repaymentId || null,
    personalShare: sourceTransaction.personalShare,
    receivableAmount: sourceTransaction.receivableAmount,
  });
}

async function findCreditCardPurchaseMirror(sourceTransaction) {
  let mirror = sourceTransaction.linkedTransactionId
    ? await Transaction.findOne({
        _id: sourceTransaction.linkedTransactionId,
        isCreditCardPurchaseMirror: true,
      })
    : null;
  if (!mirror) {
    mirror = await Transaction.findOne({
      linkedTransactionId: sourceTransaction._id,
      isCreditCardPurchaseMirror: true,
    });
  }
  return mirror;
}

async function removeCreditCardPurchaseMirror(sourceTransaction) {
  const mirror = await findCreditCardPurchaseMirror(sourceTransaction);
  const creditCardAccountId = getId(
    mirror?.accountId || sourceTransaction.creditCardAccountId,
  );
  if (!mirror && (sourceTransaction.creditCardAccountId || sourceTransaction.linkedTransactionId)) {
    throw new ApiError(500, 'Linked credit-card purchase is inconsistent');
  }
  if (mirror) {
    await Transaction.deleteOne({ _id: mirror._id });
  }

  if (sourceTransaction._id) {
    await Transaction.updateOne(
      { _id: sourceTransaction._id },
      { $unset: { creditCardAccountId: 1, linkedTransactionId: 1 } },
    );
  }

  return creditCardAccountId;
}

async function syncCreditCardPurchaseMirror(sourceTransaction, mirrorCategories = null) {
  if (!sourceTransaction.creditCardAccountId) {
    return removeCreditCardPurchaseMirror(sourceTransaction);
  }

  const creditCardAccountId = getId(sourceTransaction.creditCardAccountId);
  const categories =
    mirrorCategories ||
    (await getCreditCardMirrorCategories(
      sourceTransaction.accountId,
      sourceTransaction.categoryId,
      sourceTransaction.subcategoryId,
    ));
  let mirror = await findCreditCardPurchaseMirror(sourceTransaction);
  if (!mirror && sourceTransaction.linkedTransactionId) {
    throw new ApiError(500, 'Linked credit-card purchase is inconsistent');
  }

  if (!mirror) {
    mirror = createCreditCardMirror(sourceTransaction, creditCardAccountId, categories);
  } else {
    Object.assign(mirror, {
      type: 'expense',
      accountId: creditCardAccountId,
      creditCardAccountId,
      amount: Math.abs(sourceTransaction.amount),
      categoryId: categories.categoryId,
      subcategoryId: categories.subcategoryId,
      date: sourceTransaction.date,
      description: sourceTransaction.description,
      tags: sourceTransaction.tags,
      attachments: sourceTransaction.attachments,
      notes: sourceTransaction.notes,
      linkedTransactionId: sourceTransaction._id,
      isCreditCardPurchaseMirror: true,
      creditCardAccountId: null,
      paymentTypeId: null,
    });
  }

  await mirror.save();
  await Transaction.updateOne(
    { _id: sourceTransaction._id },
    { $set: { linkedTransactionId: mirror._id, creditCardAccountId } },
  );
  return mirror.accountId;
}

async function updateBalancesForAccounts(accountIds) {
  const uniqueAccountIds = [...new Set(accountIds.filter(Boolean).map((id) => String(getId(id))))];
  for (const id of uniqueAccountIds) {
    await updateAccountBalance(id);
  }
}

/**
 * Verify that subcategory belongs to the account and parent category
 * Ensures proper category hierarchy enforcement
 */
async function assertSubcategoryBelongsToCategory(subcategoryId, categoryId, accountId) {
  if (!subcategoryId) return null;

  // Verify subcategory exists, is active, and belongs to specified parent category
  const subcategory = await Subcategory.findOne({
    _id: subcategoryId,
    parentCategoryId: categoryId,
    accountId,
    isActive: true,
  });

  if (!subcategory) {
    throw new ApiError(400, 'Subcategory not found or does not belong to the specified category');
  }

  return subcategory;
}

/**
 * Create transaction with full validation
 * For transfers, creates two atomic documents (transfer-out and transfer-in)
 */
export async function create(userId, accountId, data) {
  if (data.type === 'transfer') {
    const accounts = await assertAccountsOwnership(accountId, data.toAccountId, userId);
    assertValidCreditCardPayment(accounts, accountId, data.toAccountId);

    const transferId = new mongoose.Types.ObjectId();
    const baseTransferData = {
      transferId,
      date: data.date || new Date(),
      description: data.description,
      tags: data.tags || [],
      attachments: data.attachments || [],
      notes: data.notes,
    };

    const magnitude = Math.abs(data.amount);
    let transferOut;
    let transferIn;
    if (data.repaymentAllocations?.length) {
      const session = await mongoose.startSession();
      try {
        await session.withTransaction(async () => {
          transferOut = new Transaction({
            ...baseTransferData,
            transferId,
            type: 'transfer-out',
            accountId,
            amount: magnitude,
          });
          transferIn = new Transaction({
            ...baseTransferData,
            transferId,
            type: 'transfer-in',
            accountId: data.toAccountId,
            amount: magnitude,
          });
          await transferOut.save({ session });
          await transferIn.save({ session });
          await allocateReservedReceipts(
            userId,
            accountId,
            data.toAccountId,
            transferId,
            magnitude,
            data.repaymentAllocations,
            baseTransferData.date,
            session,
          );
        });
      } finally {
        await session.endSession();
      }
    } else {
      transferOut = new Transaction({
        ...baseTransferData,
        transferId,
        type: 'transfer-out',
        accountId,
        amount: magnitude,
      });
      transferIn = new Transaction({
        ...baseTransferData,
        transferId,
        type: 'transfer-in',
        accountId: data.toAccountId,
        amount: magnitude,
      });
      await transferOut.save();
      await transferIn.save();
    }

    await updateAccountBalance(accountId);
    await updateAccountBalance(data.toAccountId);

    return {
      transferId,
      transferOut: transferOut.toObject(),
      transferIn: transferIn.toObject(),
      _id: transferId,
    };
  } else {
    await assertAccountOwnership(accountId, userId);

    const category = await assertCategoryBelongsToAccount(data.categoryId, accountId);
    if (category.type !== data.type) {
      throw new ApiError(400, 'Category type must match transaction type');
    }

    let creditCardMirrorCategories = null;
    if (data.creditCardAccountId) {
      if (data.type !== 'expense') {
        throw new ApiError(400, 'Credit-card payment is only supported for expenses');
      }
      await assertCreditCardPurchaseAccounts(userId, accountId, data.creditCardAccountId);
      creditCardMirrorCategories = await getCreditCardMirrorCategories(
        accountId,
        data.categoryId,
        data.subcategoryId,
      );
    } else {
      const paymentType = await assertPaymentTypeBelongsToAccount(data.paymentTypeId, accountId);
      if (paymentType.type !== data.type) {
        throw new ApiError(400, 'Payment type must match transaction type');
      }
    }

    // Validate subcategory if provided (full validation when Subcategory model exists)
    if (data.subcategoryId) {
      await assertSubcategoryBelongsToCategory(data.subcategoryId, data.categoryId, accountId);
    }

    const amount = Math.abs(data.amount);

    const repaymentId = data.sharedPayment ? new mongoose.Types.ObjectId() : null;
    const sharedPayment = data.sharedPayment;
    const transaction = new Transaction({
      type: data.type,
      accountId,
      amount,
      categoryId: data.categoryId,
      subcategoryId: data.subcategoryId || null,
      paymentTypeId: data.creditCardAccountId ? null : data.paymentTypeId,
      creditCardAccountId: data.creditCardAccountId || null,
      date: data.date || new Date(),
      description: data.description,
      tags: data.tags || [],
      attachments: data.attachments || [],
      notes: data.notes,
      isRecurring: data.isRecurring || false,
      recurringPatternId: data.recurringPatternId || null,
      ...(sharedPayment && {
        repaymentId,
        personalShare: sharedPayment.personalShare,
        receivableAmount: amount - sharedPayment.personalShare,
      }),
    });

    if (sharedPayment) {
      const session = await mongoose.startSession();
      try {
        await session.withTransaction(async () => {
          await transaction.save({ session });
          if (data.creditCardAccountId) {
            const mirror = createCreditCardMirror(
              transaction,
              data.creditCardAccountId,
              creditCardMirrorCategories,
            );
            await mirror.save({ session });
            transaction.linkedTransactionId = mirror._id;
            await transaction.save({ session });
          }
          await Repayment.create(
            [
              {
                _id: repaymentId,
                userId,
                transactionId: transaction._id,
                title: data.description || '',
                date: transaction.date,
                notes: data.notes,
                sourceAccountId: accountId,
                totalAmount: amount,
                personalShare: sharedPayment.personalShare,
                receivableAmount: amount - sharedPayment.personalShare,
                participants: sharedPayment.participants,
              },
            ],
            { session },
          );
        });
      } finally {
        await session.endSession();
      }
    } else {
      await transaction.save();
      if (data.creditCardAccountId) {
        let mirror;
        try {
          mirror = createCreditCardMirror(
            transaction,
            data.creditCardAccountId,
            creditCardMirrorCategories,
          );
          await mirror.save();
          transaction.linkedTransactionId = mirror._id;
          await transaction.save();
        } catch (error) {
          if (mirror?._id) await Transaction.deleteOne({ _id: mirror._id });
          await Transaction.deleteOne({ _id: transaction._id });
          throw error;
        }
      }
    }
    if (data.creditCardAccountId) {
      await updateBalancesForAccounts([accountId, data.creditCardAccountId]);
    } else {
      await updateAccountBalance(accountId);
    }

    return transaction;
  }
}

/**
 * Get transactions for account with filters
 */
export async function getByAccount(userId, accountId, filters = {}) {
  const account = await assertAccountOwnership(accountId, userId);

  const query = { accountId };

  if (filters.type) {
    if (filters.type === 'transfer') {
      query.type = { $in: ['transfer-out', 'transfer-in'] };
    } else {
      query.type = filters.type;
    }
  }

  if (filters.categoryId) query.categoryId = filters.categoryId;
  if (filters.subcategoryId) query.subcategoryId = filters.subcategoryId;
  if (filters.paymentTypeId) query.paymentTypeId = filters.paymentTypeId;
  if (filters.isRecurring !== undefined) query.isRecurring = filters.isRecurring;

  if (filters.startDate || filters.endDate) {
    query.date = {};
    if (filters.startDate) query.date.$gte = new Date(filters.startDate);
    if (filters.endDate) query.date.$lte = new Date(filters.endDate);
  }

  if (filters.minAmount !== null || filters.maxAmount !== null) {
    query.amount = {};
    if (filters.minAmount !== null) query.amount.$gte = filters.minAmount;
    if (filters.maxAmount !== null) query.amount.$lte = filters.maxAmount;
  }

  const transactions = await Transaction.find(query)
    .populate('categoryId')
    .populate('subcategoryId')
    .populate('paymentTypeId')
    .populate('creditCardAccountId', 'name type')
    .sort({ date: -1, createdAt: -1 })
    .limit(filters.limit || 100)
    .skip(filters.skip || 0)
    .lean();

  if (!filters.includeBalanceAfter) return transactions;

  const [history, receipts] = await Promise.all([
    Transaction.find({ accountId })
      .select(
        '_id type amount date createdAt creditCardAccountId isCreditCardPurchaseMirror',
      )
      .lean(),
    account.type === 'CREDIT_CARD'
      ? Promise.resolve([])
      : RepaymentReceipt.find({
          destinationAccountId: accountId,
          isDeleted: false,
        })
          .select('_id amount date createdAt')
          .lean(),
  ]);
  const balancesAfter = calculateAccountTransactionBalances(account, history, receipts);

  return transactions.map((transaction) => ({
    ...transaction,
    balanceAfter: balancesAfter.get(String(transaction._id)),
  }));
}

/**
 * Get transaction by ID
 */
export async function getById(userId, id, accountId) {
  await assertAccountOwnership(accountId, userId);

  const transaction = await Transaction.findOne({ _id: id, accountId })
    .populate('categoryId')
    .populate('subcategoryId')
    .populate('paymentTypeId')
    .populate('creditCardAccountId', 'name type')
    .lean();

  if (!transaction) {
    throw new ApiError(404, 'Transaction not found');
  }

  if (transaction.transferId) {
    const linkedTransaction = await Transaction.findOne({
      transferId: transaction.transferId,
      _id: { $ne: id },
    })
      .populate('categoryId')
      .populate('paymentTypeId')
      .lean();

    return {
      ...transaction,
      linkedTransaction,
    };
  }

  if (transaction.linkedTransactionId) {
    const linkedTransaction = await Transaction.findOne({
      _id: transaction.linkedTransactionId,
    })
      .populate('categoryId')
      .populate('subcategoryId')
      .populate('paymentTypeId')
      .populate('creditCardAccountId', 'name type')
      .lean();
    return { ...transaction, linkedTransaction };
  }

  return transaction;
}

async function updateCreditCardPurchase(userId, originalTransaction, id, accountId, data) {
  const categoryId = data.categoryId !== undefined ? data.categoryId : originalTransaction.categoryId;
  const subcategoryId =
    data.subcategoryId !== undefined ? data.subcategoryId : originalTransaction.subcategoryId;
  const creditCardAccountId =
    data.creditCardAccountId !== undefined
      ? data.creditCardAccountId
      : originalTransaction.creditCardAccountId;

  const category = await assertCategoryBelongsToAccount(categoryId, accountId);
  if (category.type !== 'expense') {
    throw new ApiError(400, 'Category type must match transaction type');
  }

  let paymentTypeId;
  let mirrorCategories = null;
  if (creditCardAccountId) {
    await assertCreditCardPurchaseAccounts(userId, accountId, creditCardAccountId);
    mirrorCategories = await getCreditCardMirrorCategories(
      accountId,
      categoryId,
      subcategoryId,
    );
    paymentTypeId = null;
  } else {
    paymentTypeId =
      data.paymentTypeId !== undefined
        ? data.paymentTypeId
        : originalTransaction.paymentTypeId;
    if (!paymentTypeId) {
      throw new ApiError(400, 'Payment type is required unless paying by credit card');
    }
    const paymentType = await assertPaymentTypeBelongsToAccount(paymentTypeId, accountId);
    if (paymentType.type !== 'expense') {
      throw new ApiError(400, 'Payment type must match transaction type');
    }
  }

  if (subcategoryId) {
    await assertSubcategoryBelongsToCategory(subcategoryId, categoryId, accountId);
  }

  const oldCreditCardAccountId = originalTransaction.creditCardAccountId;
  const updateData = {
    type: 'expense',
    categoryId,
    subcategoryId: subcategoryId || null,
    paymentTypeId,
    creditCardAccountId: creditCardAccountId || null,
  };
  if (data.amount !== undefined) updateData.amount = Math.abs(data.amount);
  if (data.description !== undefined) updateData.description = data.description;
  if (data.date !== undefined) updateData.date = data.date;
  if (data.tags !== undefined) updateData.tags = data.tags;
  if (data.attachments !== undefined) updateData.attachments = data.attachments;
  if (data.notes !== undefined) updateData.notes = data.notes;
  if (data.isRecurring !== undefined) updateData.isRecurring = data.isRecurring;
  if (data.recurringPatternId !== undefined)
    updateData.recurringPatternId = data.recurringPatternId;

  const updatedDocument = await Transaction.findOne({ _id: id, accountId });
  if (!updatedDocument) {
    throw new ApiError(404, 'Transaction not found');
  }
  Object.assign(updatedDocument, updateData);
  await updatedDocument.save();
  const updatedTransaction = updatedDocument.toObject();

  await syncCreditCardPurchaseMirror(updatedTransaction, mirrorCategories);
  await updateBalancesForAccounts([
    accountId,
    oldCreditCardAccountId,
    creditCardAccountId,
  ]);
  await syncLinkedSavingsEntry(updatedTransaction);

  const populatedTransaction = await Transaction.findById(id)
    .populate('categoryId')
    .populate('subcategoryId')
    .populate('paymentTypeId')
    .populate('creditCardAccountId', 'name type')
    .lean();
  const linkedTransaction = populatedTransaction.linkedTransactionId
    ? await Transaction.findById(populatedTransaction.linkedTransactionId)
        .populate('categoryId')
        .populate('subcategoryId')
        .populate('paymentTypeId')
        .populate('creditCardAccountId', 'name type')
        .lean()
    : null;

  return { ...populatedTransaction, ...(linkedTransaction && { linkedTransaction }) };
}

export async function update(userId, id, accountId, data) {
  let originalTransaction = await Transaction.findOne({ _id: id }).lean();

  if (!originalTransaction) {
    throw new ApiError(404, 'Transaction not found');
  }

  await assertAccountOwnership(originalTransaction.accountId, userId);

  if (originalTransaction.isCreditCardPurchaseMirror) {
    const sourceTransaction = await Transaction.findOne({
      _id: originalTransaction.linkedTransactionId,
      creditCardAccountId: originalTransaction.accountId,
      isCreditCardPurchaseMirror: { $ne: true },
    }).lean();
    if (!sourceTransaction) {
      throw new ApiError(500, 'Linked credit-card purchase is inconsistent');
    }
    await assertAccountOwnership(sourceTransaction.accountId, userId);
    originalTransaction = sourceTransaction;
    id = sourceTransaction._id;
    accountId = sourceTransaction.accountId;
  }

  if (accountId && String(accountId) !== String(originalTransaction.accountId)) {
    accountId = originalTransaction.accountId;
  }

  if (originalTransaction.type === 'transfer-in' && originalTransaction.transferId) {
    const transferOut = await Transaction.findOne({
      transferId: originalTransaction.transferId,
      type: 'transfer-out',
    }).lean();

    if (transferOut) {
      originalTransaction = transferOut;
      id = transferOut._id;
      accountId = transferOut.accountId;
    }
  }

  if (originalTransaction.repaymentId) {
    throw new ApiError(409, 'SHARED_EXPENSE_EDIT_VIA_REPAYMENT');
  }

  const isOriginalTransfer =
    originalTransaction.type === 'transfer-out' || originalTransaction.type === 'transfer-in';
  const newType = data.type ? (data.type === 'transfer' ? 'transfer-out' : data.type) : null;
  const isNewTypeTransfer = newType && (newType === 'transfer-out' || newType === 'transfer-in');

  if (
    originalTransaction.type === 'expense' &&
    (originalTransaction.creditCardAccountId || data.creditCardAccountId) &&
    (!newType || newType === 'expense')
  ) {
    return updateCreditCardPurchase(userId, originalTransaction, id, accountId, data);
  }

  if (data.type && newType !== originalTransaction.type) {
    if (originalTransaction.type === 'transfer-in') {
      throw new ApiError(
        400,
        'Cannot edit transfer-in directly. Edit the transfer-out transaction instead.',
      );
    }

    if (!isOriginalTransfer && data.type === 'transfer') {
      if (!data.toAccountId) {
        throw new ApiError(400, 'Destination account is required to convert to transfer');
      }
      const accounts = await assertAccountsOwnership(accountId, data.toAccountId, userId);
      assertValidCreditCardPayment(accounts, accountId, data.toAccountId);

      if (accountId === data.toAccountId) {
        throw new ApiError(400, 'Cannot transfer to the same account');
      }

      const transferId = new mongoose.Types.ObjectId();
      const magnitude = Math.abs(data.amount || originalTransaction.amount);

      const baseTransferData = {
        transferId,
        date: data.date || originalTransaction.date,
        description:
          data.description !== undefined ? data.description : originalTransaction.description,
        tags: data.tags !== undefined ? data.tags : originalTransaction.tags,
        attachments:
          data.attachments !== undefined ? data.attachments : originalTransaction.attachments,
        notes: data.notes !== undefined ? data.notes : originalTransaction.notes,
      };

      if (originalTransaction.creditCardAccountId) {
        const oldCreditCardAccountId =
          await removeCreditCardPurchaseMirror(originalTransaction);
        await updateAccountBalance(oldCreditCardAccountId);
      }
      await Transaction.deleteOne({ _id: id });
      const transferOut = new Transaction({
        ...baseTransferData,
        type: 'transfer-out',
        accountId: accountId,
        amount: magnitude,
      });
      const transferIn = new Transaction({
        ...baseTransferData,
        type: 'transfer-in',
        accountId: data.toAccountId,
        amount: magnitude,
      });

      await transferOut.save();
      await transferIn.save();
      await updateAccountBalance(accountId);
      await updateAccountBalance(data.toAccountId);
      await removeLinkedSavingsEntry(id);

      return {
        transferId,
        transferOut: transferOut.toObject(),
        transferIn: transferIn.toObject(),
        _id: transferId,
      };
    }

    if (isOriginalTransfer && newType && (newType === 'expense' || newType === 'income')) {
      if (!data.categoryId) {
        throw new ApiError(400, `Category is required to convert transfer to ${newType}`);
      }
      if (!data.paymentTypeId && !data.creditCardAccountId) {
        throw new ApiError(400, `Payment type is required to convert transfer to ${newType}`);
      }

      const category = await assertCategoryBelongsToAccount(data.categoryId, accountId);
      if (category.type !== newType) {
        throw new ApiError(400, `Category type must match transaction type (${newType})`);
      }
      let mirrorCategories = null;
      if (data.creditCardAccountId) {
        if (newType !== 'expense') {
          throw new ApiError(400, 'Credit-card payment is only supported for expenses');
        }
        await assertCreditCardPurchaseAccounts(userId, accountId, data.creditCardAccountId);
        mirrorCategories = await getCreditCardMirrorCategories(
          accountId,
          data.categoryId,
          data.subcategoryId,
        );
      } else {
        const paymentType = await assertPaymentTypeBelongsToAccount(
          data.paymentTypeId,
          accountId,
        );
        if (paymentType.type !== newType) {
          throw new ApiError(400, `Payment type type must match transaction type (${newType})`);
        }
      }
      const linkedTransferId = originalTransaction.transferId;
      if (linkedTransferId) {
        const linkedTx = await Transaction.findOne({
          transferId: linkedTransferId,
          type: 'transfer-in',
        });
        await Transaction.deleteOne({
          transferId: linkedTransferId,
          type: 'transfer-in',
        });
        if (linkedTx) {
          await updateAccountBalance(linkedTx.accountId);
        }
      }
      const amount = Math.abs(data.amount || originalTransaction.amount);
      const transactionDocument = await Transaction.findOne({ _id: id, accountId });
      if (!transactionDocument) {
        throw new ApiError(404, 'Transaction not found');
      }
      Object.assign(transactionDocument, {
          type: newType,
          amount: amount,
          categoryId: data.categoryId,
          subcategoryId: data.subcategoryId || null,
          paymentTypeId: data.creditCardAccountId ? null : data.paymentTypeId,
          creditCardAccountId: data.creditCardAccountId || null,
          transferId: undefined,
          description:
            data.description !== undefined ? data.description : originalTransaction.description,
          date: data.date !== undefined ? data.date : originalTransaction.date,
          tags: data.tags !== undefined ? data.tags : originalTransaction.tags,
          attachments:
            data.attachments !== undefined ? data.attachments : originalTransaction.attachments,
          notes: data.notes !== undefined ? data.notes : originalTransaction.notes,
          isRecurring:
            data.isRecurring !== undefined ? data.isRecurring : originalTransaction.isRecurring,
          recurringPatternId:
            data.recurringPatternId !== undefined
              ? data.recurringPatternId
              : originalTransaction.recurringPatternId,
        });
      transactionDocument.transferId = undefined;
      await transactionDocument.save();
      const updatedTransaction = transactionDocument.toObject();

      await updateAccountBalance(accountId);
      if (data.creditCardAccountId) {
        await syncCreditCardPurchaseMirror(updatedTransaction, mirrorCategories);
        await updateAccountBalance(data.creditCardAccountId);
      }
      await syncLinkedSavingsEntry(updatedTransaction);

      return updatedTransaction;
    }

    if (!isOriginalTransfer && !isNewTypeTransfer && ['expense', 'income'].includes(newType)) {
      let mirrorCategories = null;
      if (data.categoryId) {
        const category = await assertCategoryBelongsToAccount(data.categoryId, accountId);
        if (category.type !== newType) {
          throw new ApiError(400, 'Category type must match transaction type');
        }
      }
      if (data.creditCardAccountId) {
        if (newType !== 'expense') {
          throw new ApiError(400, 'Credit-card payment is only supported for expenses');
        }
        await assertCreditCardPurchaseAccounts(userId, accountId, data.creditCardAccountId);
        mirrorCategories = await getCreditCardMirrorCategories(
          accountId,
          data.categoryId || originalTransaction.categoryId,
          data.subcategoryId !== undefined
            ? data.subcategoryId
            : originalTransaction.subcategoryId,
        );
      } else if (data.paymentTypeId) {
        const paymentType = await assertPaymentTypeBelongsToAccount(data.paymentTypeId, accountId);
        if (paymentType.type !== newType) {
          throw new ApiError(400, 'Payment type must match transaction type');
        }
      } else if (newType === 'expense' && !originalTransaction.creditCardAccountId) {
        throw new ApiError(400, 'Payment type is required unless paying by credit card');
      }
      if (data.subcategoryId) {
        await assertSubcategoryBelongsToCategory(data.subcategoryId, data.categoryId, accountId);
      }

      const oldCreditCardAccountId = originalTransaction.creditCardAccountId;
      if (oldCreditCardAccountId && newType !== 'expense') {
        await removeCreditCardPurchaseMirror(originalTransaction);
        await updateAccountBalance(oldCreditCardAccountId);
      }

      const updateData = {
        type: newType,
      };

      if (data.amount !== undefined) updateData.amount = Math.abs(data.amount);
      if (data.categoryId !== undefined) updateData.categoryId = data.categoryId;
      if (data.subcategoryId !== undefined) updateData.subcategoryId = data.subcategoryId;
      if (data.paymentTypeId !== undefined || data.creditCardAccountId) {
        updateData.paymentTypeId = data.creditCardAccountId ? null : data.paymentTypeId;
      }
      if (data.creditCardAccountId !== undefined || oldCreditCardAccountId) {
        updateData.creditCardAccountId = data.creditCardAccountId || null;
        if (newType !== 'expense') updateData.linkedTransactionId = null;
      }
      if (data.description !== undefined) updateData.description = data.description;
      if (data.date !== undefined) updateData.date = data.date;
      if (data.tags !== undefined) updateData.tags = data.tags;
      if (data.attachments !== undefined) updateData.attachments = data.attachments;
      if (data.notes !== undefined) updateData.notes = data.notes;
      if (data.isRecurring !== undefined) updateData.isRecurring = data.isRecurring;
      if (data.recurringPatternId !== undefined)
        updateData.recurringPatternId = data.recurringPatternId;

      let updatedTransaction;
      if (data.creditCardAccountId || oldCreditCardAccountId) {
        const transactionDocument = await Transaction.findOne({ _id: id, accountId });
        if (!transactionDocument) {
          throw new ApiError(404, 'Transaction not found');
        }
        Object.assign(transactionDocument, updateData);
        await transactionDocument.save();
        updatedTransaction = transactionDocument.toObject();
      } else {
        updatedTransaction = await Transaction.findOneAndUpdate(
          { _id: id, accountId },
          updateData,
          { new: true, runValidators: true },
        )
          .populate('categoryId')
          .populate('subcategoryId')
          .populate('paymentTypeId')
          .lean();
      }
      await updateAccountBalance(accountId);
      if (data.creditCardAccountId) {
        await syncCreditCardPurchaseMirror(updatedTransaction, mirrorCategories);
        await updateAccountBalance(data.creditCardAccountId);
      }
      await syncLinkedSavingsEntry(updatedTransaction);

      return updatedTransaction;
    }
    throw new ApiError(
      400,
      `Cannot convert transaction type from ${originalTransaction.type} to ${data.type}`,
    );
  }

  const updateData = {};
  if (data.description !== undefined) updateData.description = data.description;
  if (data.date !== undefined) updateData.date = data.date;
  if (data.tags !== undefined) updateData.tags = data.tags;
  if (data.attachments !== undefined) updateData.attachments = data.attachments;
  if (data.notes !== undefined) updateData.notes = data.notes;

  if (!isOriginalTransfer) {
    if (data.amount !== undefined) {
      updateData.amount = Math.abs(data.amount);
    }
    if (data.categoryId !== undefined) updateData.categoryId = data.categoryId;
    if (data.subcategoryId !== undefined) updateData.subcategoryId = data.subcategoryId;
    if (data.paymentTypeId !== undefined) updateData.paymentTypeId = data.paymentTypeId;
    if (data.isRecurring !== undefined) updateData.isRecurring = data.isRecurring;
    if (data.recurringPatternId !== undefined)
      updateData.recurringPatternId = data.recurringPatternId;

    const updatedTransaction = await Transaction.findOneAndUpdate(
      { _id: id, accountId },
      updateData,
      { new: true, runValidators: true },
    )
      .populate('categoryId')
      .populate('subcategoryId')
      .populate('paymentTypeId')
      .lean();
    await updateAccountBalance(accountId);
    await syncLinkedSavingsEntry(updatedTransaction);

    return updatedTransaction;
  }

  if (isOriginalTransfer) {
    const oldSourceAccountId = accountId;
    let oldLinkedTx = null;
    let oldDestinationAccountId = null;
    if (originalTransaction.transferId) {
      oldLinkedTx = await Transaction.findOne({
        transferId: originalTransaction.transferId,
        _id: { $ne: id },
      });
      if (!oldLinkedTx) {
        throw new ApiError(500, 'Linked transfer transaction not found. Data integrity issue.');
      }
      oldDestinationAccountId = oldLinkedTx.accountId;
    }
    if (originalTransaction.transferId) {
      const allocations = await CreditCardRepaymentAllocation.find({
        transferId: originalTransaction.transferId,
        userId,
        isDeleted: false,
      }).lean();
      if (allocations.length) {
        const allocatedTotal = allocations.reduce((sum, item) => sum + Number(item.amount), 0);
        const resultingAmount = Math.abs(data.amount ?? originalTransaction.amount);
        if (
          (data.type && data.type !== 'transfer') ||
          (data.accountId && String(data.accountId) !== String(oldSourceAccountId)) ||
          data.date !== undefined ||
          (data.toAccountId &&
            String(data.toAccountId) !== String(oldDestinationAccountId)) ||
          resultingAmount + 0.005 < allocatedTotal
        ) {
          throw new ApiError(409, 'TRANSFER_HAS_CARD_REPAYMENT_ALLOCATIONS');
        }
      }
    }

    if (data.accountId && data.accountId !== oldSourceAccountId) {
      if (data.accountId === (data.toAccountId || oldDestinationAccountId)) {
        throw new ApiError(400, 'Cannot transfer from and to the same account');
      }
      await assertAccountOwnership(data.accountId, userId);
      const destinationAccountId = data.toAccountId || oldDestinationAccountId;
      if (destinationAccountId) {
        const accounts = await assertAccountsOwnership(
          data.accountId,
          destinationAccountId,
          userId,
        );
        assertValidCreditCardPayment(accounts, data.accountId, destinationAccountId);
      }
      await Transaction.updateOne({ _id: id, type: 'transfer-out' }, { accountId: data.accountId });
      await updateAccountBalance(oldSourceAccountId);
      await updateAccountBalance(data.accountId);
    }
    if (data.amount !== undefined && originalTransaction.transferId) {
      const newAmount = Math.abs(data.amount);
      await Transaction.updateOne(
        { _id: id, type: 'transfer-out' },
        { amount: newAmount, ...updateData },
      );
      await Transaction.updateOne(
        { transferId: originalTransaction.transferId, type: 'transfer-in' },
        { amount: newAmount, ...updateData },
      );

      const finalSourceAccountId = data.accountId || oldSourceAccountId;
      if (oldLinkedTx) {
        await updateAccountBalance(finalSourceAccountId);
        await updateAccountBalance(oldLinkedTx.accountId);
      }
    } else if (originalTransaction.transferId) {
      await Transaction.updateOne({ _id: id, type: 'transfer-out' }, updateData);
      await Transaction.updateOne(
        { transferId: originalTransaction.transferId, type: 'transfer-in' },
        updateData,
      );
    }
    if (data.toAccountId && originalTransaction.transferId) {
      const finalSourceAccountId = data.accountId || oldSourceAccountId;
      if (data.toAccountId === finalSourceAccountId) {
        throw new ApiError(400, 'Cannot transfer to the same account');
      }
      const accounts = await assertAccountsOwnership(finalSourceAccountId, data.toAccountId, userId);
      assertValidCreditCardPayment(accounts, finalSourceAccountId, data.toAccountId);
      const linkedTx = await Transaction.findOne({
        transferId: originalTransaction.transferId,
        type: 'transfer-in',
      });

      if (linkedTx) {
        await Transaction.updateOne({ _id: linkedTx._id }, { accountId: data.toAccountId });
        await updateAccountBalance(linkedTx.accountId);
        await updateAccountBalance(data.toAccountId);
      }
    }
  }
  const updatedTransaction = await Transaction.findOne({ _id: id })
    .populate('categoryId')
    .populate('subcategoryId')
    .populate('paymentTypeId')
    .lean();

  if (!updatedTransaction) {
    throw new ApiError(404, 'Transaction not found after update');
  }

  if (updatedTransaction.transferId) {
    const linkedTransaction = await Transaction.findOne({
      transferId: updatedTransaction.transferId,
      _id: { $ne: id },
    })
      .populate('categoryId')
      .populate('subcategoryId')
      .populate('paymentTypeId')
      .lean();

    return {
      ...updatedTransaction,
      linkedTransaction,
    };
  }

  return updatedTransaction;
}

/**
 * Delete transaction
 * For transfers, deletes both transfer-out and transfer-in documents
 */
export async function remove(userId, id, accountId) {
  await assertAccountOwnership(accountId, userId);

  const transaction = await Transaction.findOne({ _id: id, accountId });
  if (!transaction) {
    throw new ApiError(404, 'Transaction not found');
  }

  if (transaction.transferId) {
    const transferOut = await Transaction.findOne({
      type: 'transfer-out',
      transferId: transaction.transferId,
    });
    const transferIn = await Transaction.findOne({
      type: 'transfer-in',
      transferId: transaction.transferId,
    });

    if (!transferOut || !transferIn) {
      throw new ApiError(500, 'Transfer documents are inconsistent');
    }

    const activeAllocations = await CreditCardRepaymentAllocation.exists({
      transferId: transaction.transferId,
      userId,
      isDeleted: false,
    });
    if (activeAllocations) {
      const session = await mongoose.startSession();
      try {
        await session.withTransaction(async () => {
          await reverseTransferAllocations(transaction.transferId, userId, session);
          await Transaction.deleteOne({ _id: transferOut._id }, { session });
          await Transaction.deleteOne({ _id: transferIn._id }, { session });
        });
      } finally {
        await session.endSession();
      }
    } else {
      await Transaction.deleteOne({ _id: transferOut._id });
      await Transaction.deleteOne({ _id: transferIn._id });
    }

    await updateAccountBalance(transferOut.accountId);
    await updateAccountBalance(transferIn.accountId);

    return { transferOut: transferOut.toObject(), transferIn: transferIn.toObject() };
  } else {
    if (transaction.repaymentId) {
      throw new ApiError(409, 'SHARED_EXPENSE_DELETE_REPAYMENT_FIRST');
    }

    if (transaction.isCreditCardPurchaseMirror) {
      const sourceTransaction = await Transaction.findOne({
        _id: transaction.linkedTransactionId,
        creditCardAccountId: accountId,
        isCreditCardPurchaseMirror: { $ne: true },
      });
      if (!sourceTransaction) {
        throw new ApiError(500, 'Linked credit-card purchase is inconsistent');
      }
      await assertAccountOwnership(sourceTransaction.accountId, userId);
      await Transaction.deleteOne({ _id: transaction._id });
      await Transaction.deleteOne({ _id: sourceTransaction._id });
      await updateBalancesForAccounts([accountId, sourceTransaction.accountId]);
      await removeLinkedSavingsEntry(sourceTransaction._id);
      return transaction;
    }

    let linkedCreditCardAccountId = null;
    if (transaction.creditCardAccountId) {
      const mirror = transaction.linkedTransactionId
        ? await Transaction.findOne({
            _id: transaction.linkedTransactionId,
            isCreditCardPurchaseMirror: true,
          })
        : null;
      if (!mirror) {
        throw new ApiError(500, 'Linked credit-card purchase is inconsistent');
      }
      linkedCreditCardAccountId = mirror.accountId;
      await Transaction.deleteOne({ _id: mirror._id });
    }

    const result = await Transaction.findOneAndDelete({ _id: id, accountId });

    if (result) {
      await updateBalancesForAccounts([accountId, linkedCreditCardAccountId]);
      await removeLinkedSavingsEntry(id);
    }

    return result;
  }
}

/**
 * Get transaction statistics
 */
export async function getStats(userId, accountId, startDate, endDate) {
  const account = await assertAccountOwnership(accountId, userId);

  if (account.type === 'INVESTMENTS') {
    return {
      income: { total: 0, count: 0 },
      expense: { total: 0, count: 0 },
      transferOut: { total: 0, count: 0 },
      transferIn: { total: 0, count: 0 },
      creditCardPurchaseMirrorExpense: 0,
      creditCardExpenses: 0,
      repaymentReceived: 0,
    };
  }

  const accountObjectId = new mongoose.Types.ObjectId(accountId);

  const match = { accountId: accountObjectId };

  if (startDate || endDate) {
    match.date = {};
    if (startDate) match.date.$gte = new Date(startDate);
    if (endDate) match.date.$lte = new Date(endDate);
  }

  let budgetYear = new Date().getFullYear();
  let budgetMonth = new Date().getMonth() + 1;
  if (startDate) {
    const sd = new Date(startDate);
    budgetYear = sd.getFullYear();
    budgetMonth = sd.getMonth() + 1;
  }

  const receiptMatch = {
    userId,
    destinationAccountId: accountObjectId,
    isDeleted: false,
  };
  if (match.date) receiptMatch.date = match.date;

  const [stats, repaymentTotals] = await Promise.all([
    Transaction.aggregate([
      { $match: match },
      {
        $group: {
          _id: '$type',
          total: {
            $sum: {
              $cond: [
                { $eq: ['$type', 'expense'] },
                { $ifNull: ['$personalShare', '$amount'] },
                '$amount',
              ],
            },
          },
          count: { $sum: 1 },
          creditCardPurchaseMirrorExpense: {
            $sum: {
              $cond: [
                {
                  $and: [
                    { $eq: ['$type', 'expense'] },
                    { $eq: ['$isCreditCardPurchaseMirror', true] },
                  ],
                },
                { $abs: { $ifNull: ['$personalShare', '$amount'] } },
                0,
              ],
            },
          },
          creditCardExpenses: {
            $sum: {
              $cond: [
                {
                  $and: [
                    { $eq: ['$type', 'expense'] },
                    {
                      $or: [
                        { $eq: ['$isCreditCardPurchaseMirror', true] },
                        { $ne: [{ $ifNull: ['$creditCardAccountId', null] }, null] },
                      ],
                    },
                  ],
                },
                { $abs: { $ifNull: ['$personalShare', '$amount'] } },
                0,
              ],
            },
          },
        },
      },
    ]),
    RepaymentReceipt.aggregate([
      { $match: receiptMatch },
      { $group: { _id: null, total: { $sum: '$amount' } } },
    ]),
  ]);

  const result = {
    income: { total: 0, count: 0 },
    expense: { total: 0, count: 0 },
    transferOut: { total: 0, count: 0 },
    transferIn: { total: 0, count: 0 },
    creditCardPurchaseMirrorExpense: 0,
    creditCardExpenses: 0,
    repaymentReceived: Number(repaymentTotals[0]?.total || 0),
  };

  stats.forEach((stat) => {
    const absTotal = Math.abs(stat.total);

    if (stat._id === 'income') {
      result.income = { total: absTotal, count: stat.count };
    } else if (stat._id === 'expense') {
      result.expense = { total: absTotal, count: stat.count };
      result.creditCardPurchaseMirrorExpense = stat.creditCardPurchaseMirrorExpense || 0;
      result.creditCardExpenses = stat.creditCardExpenses || 0;
    } else if (stat._id === 'transfer-out') {
      result.transferOut = { total: absTotal, count: stat.count };
    } else if (stat._id === 'transfer-in') {
      result.transferIn = { total: absTotal, count: stat.count };
    }
  });

  return result;
}

/**
 * Get category-wise analytics with income/expense breakdown
 */
export async function getCategoryWiseAnalytics(
  userId,
  accountId,
  startDate,
  endDate,
  type,
  budgetMonth,
  budgetYear,
) {
  const account = await assertAccountOwnership(accountId, userId);
  if (account.type === 'INVESTMENTS') return [];

  const accountObjectId = new mongoose.Types.ObjectId(accountId);

  const match = {
    accountId: accountObjectId,
    type: { $in: ['income', 'expense'] }, // Exclude transfers
  };

  if (type && ['income', 'expense'].includes(type)) {
    match.type = type;
  }

  if (startDate || endDate) {
    match.date = {};
    if (startDate) match.date.$gte = new Date(startDate);
    if (endDate) match.date.$lte = new Date(endDate);
  }

  const budgetPeriod = resolveBudgetPeriod(startDate, endDate, budgetMonth, budgetYear);

  const analytics = await Transaction.aggregate([
    { $match: match },
    {
      $group: {
        _id: {
          categoryId: '$categoryId',
          subcategoryId: '$subcategoryId',
        },
        total: {
          $sum: {
            $cond: [
              { $eq: ['$type', 'expense'] },
              { $ifNull: ['$personalShare', '$amount'] },
              '$amount',
            ],
          },
        },
        count: { $sum: 1 },
      },
    },
    {
      $lookup: {
        from: 'categories',
        localField: '_id.categoryId',
        foreignField: '_id',
        as: 'categoryData',
      },
    },
    {
      $unwind: '$categoryData',
    },
    {
      $lookup: {
        from: 'subcategories',
        localField: '_id.subcategoryId',
        foreignField: '_id',
        as: 'subcategoryData',
      },
    },
    { $unwind: { path: '$subcategoryData', preserveNullAndEmptyArrays: true } },
    {
      $sort: { total: -1 },
    },
  ]);
  if (!Array.isArray(analytics)) {
    logger.error('[transactionService] aggregation returned non-array');
    throw new ApiError(500, 'Failed to compute analytics');
  }

  const budgets =
    type === 'income'
      ? []
      : await budgetService.getByAccountMonth(
          userId,
          accountId,
          budgetPeriod.year,
          budgetPeriod.month,
        );

  return buildCategoryAnalytics(analytics, budgets);
}
