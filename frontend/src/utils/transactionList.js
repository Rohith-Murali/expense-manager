const getId = (value) => (typeof value === 'string' ? value : value?._id);

const isTransfer = (type) => type === 'transfer' || type === 'transfer-out';

const matchesType = (transaction, type) => {
  if (!type) return true;
  if (isTransfer(type)) {
    return transaction.type === 'transfer-out' || transaction.type === 'transfer-in';
  }
  return transaction.type === type;
};

const matchesMode = (transaction, mode) => {
  if (!mode || mode === 'all') return true;
  if (mode === 'transfer') {
    return transaction.type === 'transfer-out' || transaction.type === 'transfer-in';
  }
  return transaction.type === mode;
};

const dateKey = (date) => {
  const parsedDate = new Date(date);
  return Number.isNaN(parsedDate.getTime()) ? '' : parsedDate.toISOString().slice(0, 10);
};

export const getTransactionDisplayAmount = (transaction) =>
  Math.abs(
    Number(
      transaction?.type === 'expense' && transaction.repaymentId
        ? transaction.personalShare ?? transaction.amount
        : transaction?.amount,
    ) || 0,
  );

export const getCombinedTransactionRows = (transactions = [], accountId = '') =>
  accountId
    ? transactions.filter((transaction) => transaction.__accountId === accountId)
    : transactions.filter((transaction) => !transaction.isCreditCardPurchaseMirror);

export const filterAndSortTransactions = ({
  transactions = [],
  searchTerm = '',
  filters = {},
  mode = 'all',
  sortOrder = 'date-desc',
}) => {
  const query = searchTerm.trim().toLowerCase();
  const filtered = transactions.filter((transaction) => {
    if (!matchesMode(transaction, mode) || !matchesType(transaction, filters.type)) return false;

    if (filters.categoryId && getId(transaction.categoryId) !== filters.categoryId) return false;
    if (filters.subcategoryId && getId(transaction.subcategoryId) !== filters.subcategoryId) return false;
    if (filters.paymentTypeId) {
      const paymentTypeId = transaction.creditCardAccountId
        ? `credit-card:${getId(transaction.creditCardAccountId)}`
        : getId(transaction.paymentTypeId);
      if (paymentTypeId !== filters.paymentTypeId) return false;
    }

    if (query) {
      const searchableValues = [
        transaction.description,
        transaction.categoryId?.name,
        transaction.subcategoryId?.name,
        transaction.paymentTypeId?.name,
        transaction.creditCardAccountId?.name,
        transaction.__accountName,
        getTransactionDisplayAmount(transaction),
        transaction.amount,
      ];
      if (!searchableValues.some((value) => String(value ?? '').toLowerCase().includes(query))) {
        return false;
      }
    }

    const transactionDate = dateKey(transaction.date);
    if (filters.startDate && (!transactionDate || transactionDate < filters.startDate)) return false;
    if (filters.endDate && (!transactionDate || transactionDate > filters.endDate)) return false;

    const amount = getTransactionDisplayAmount(transaction);
    if (filters.minAmount !== '' && amount < Number(filters.minAmount)) return false;
    if (filters.maxAmount !== '' && amount > Number(filters.maxAmount)) return false;

    return true;
  });

  const sortDirection = sortOrder.endsWith('asc') ? 1 : -1;
  if (sortOrder.startsWith('amount')) {
    filtered.sort(
      (a, b) => (getTransactionDisplayAmount(a) - getTransactionDisplayAmount(b)) * sortDirection,
    );
  } else {
    filtered.sort(
      (a, b) => (new Date(a.date).getTime() - new Date(b.date).getTime()) * sortDirection,
    );
  }

  return filtered;
};
