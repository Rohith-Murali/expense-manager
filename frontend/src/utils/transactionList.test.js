import test from 'node:test';
import assert from 'node:assert/strict';
import { filterAndSortTransactions } from './transactionList.js';

test('filters transactions by selected subcategory', () => {
  const transactions = [
    { _id: 'matching', date: '2026-01-02T10:00:00Z', categoryId: 'food', subcategoryId: 'dinner' },
    { _id: 'other-subcategory', date: '2026-01-02T10:00:00Z', categoryId: 'food', subcategoryId: { _id: 'lunch' } },
    { _id: 'other-category', date: '2026-01-02T10:00:00Z', categoryId: 'travel', subcategoryId: 'dinner' },
  ];

  const result = filterAndSortTransactions({
    transactions,
    filters: { categoryId: 'food', subcategoryId: 'dinner' },
  });

  assert.deepEqual(result.map((transaction) => transaction._id), ['matching']);
});
