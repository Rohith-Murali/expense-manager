export function calculateAccountTransactionBalances(account, history, receipts) {
  const events = [
    ...history.map((transaction) => ({
      id: String(transaction._id),
      date: transaction.date,
      createdAt: transaction.createdAt,
      transaction,
    })),
    ...receipts.map((receipt) => ({
      id: String(receipt._id),
      date: receipt.date,
      createdAt: receipt.createdAt,
      receipt,
    })),
  ];

  events.sort((left, right) => {
    const dateDifference = new Date(left.date).getTime() - new Date(right.date).getTime();
    if (dateDifference !== 0) return dateDifference;
    const createdDifference =
      new Date(left.createdAt).getTime() - new Date(right.createdAt).getTime();
    if (createdDifference !== 0) return createdDifference;
    return left.id.localeCompare(right.id);
  });

  const isCreditCard = account.type === 'CREDIT_CARD';
  let balance = account.openingBalance || 0;
  const balancesAfter = new Map();
  for (const event of events) {
    if (event.receipt) {
      balance += event.receipt.amount;
      continue;
    }

    const transaction = event.transaction;
    const amount = Math.abs(transaction.amount || 0);
    switch (transaction.type) {
      case 'income':
        balance += isCreditCard ? -amount : amount;
        break;
      case 'expense':
        if (transaction.isCreditCardPurchaseMirror || !transaction.creditCardAccountId) {
          balance += isCreditCard ? amount : -amount;
        }
        break;
      case 'transfer-in':
        balance += isCreditCard ? -amount : amount;
        break;
      case 'transfer-out':
        balance += isCreditCard ? amount : -amount;
        break;
    }
    balancesAfter.set(event.id, balance);
  }

  return balancesAfter;
}
