import assert from 'node:assert/strict';
import test from 'node:test';

import {
  getCombinedAccountBalance,
  getFinancialActivityAccounts,
} from './financialOverview.js';

test('excludes investment accounts from global activity and balance totals', () => {
  const accounts = [
    { type: 'BANK', currentBalance: 1200 },
    { type: 'SAVINGS', currentBalance: 300 },
    { type: 'INVESTMENTS', currentBalance: 5000 },
  ];

  assert.deepEqual(
    getFinancialActivityAccounts(accounts).map((account) => account.type),
    ['BANK', 'SAVINGS'],
  );
  assert.equal(getCombinedAccountBalance(accounts), 1500);
});
