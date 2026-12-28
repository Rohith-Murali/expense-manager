import assert from 'node:assert/strict';
import test from 'node:test';

import { calculateAccountTransactionBalances } from './accountTransactionBalances.js';

test('calculates historical asset balances including repayment receipts', () => {
  const date = (day) => new Date(`2026-01-${String(day).padStart(2, '0')}T12:00:00Z`);
  const history = [
    { _id: 'income', type: 'income', amount: 50, date: date(1), createdAt: date(1) },
    {
      _id: 'card-expense',
      type: 'expense',
      amount: 80,
      date: date(2),
      createdAt: date(2),
      creditCardAccountId: 'card',
    },
    { _id: 'expense', type: 'expense', amount: 30, date: date(4), createdAt: date(4) },
    {
      _id: 'transfer-out',
      type: 'transfer-out',
      amount: 10,
      date: date(5),
      createdAt: date(5),
    },
    {
      _id: 'transfer-in',
      type: 'transfer-in',
      amount: 20,
      date: date(6),
      createdAt: date(6),
    },
  ];
  const receipts = [
    { _id: 'receipt', amount: 25, date: date(3), createdAt: date(3) },
  ];

  const balances = calculateAccountTransactionBalances(
    { type: 'BANK', openingBalance: 100 },
    history,
    receipts,
  );

  assert.equal(balances.get('income'), 150);
  assert.equal(balances.get('card-expense'), 150);
  assert.equal(balances.get('expense'), 145);
  assert.equal(balances.get('transfer-out'), 135);
  assert.equal(balances.get('transfer-in'), 155);
});

test('calculates historical credit card balances with liability directions', () => {
  const date = new Date('2026-01-01T12:00:00Z');
  const history = [
    {
      _id: 'purchase',
      type: 'expense',
      amount: 500,
      date,
      createdAt: date,
      isCreditCardPurchaseMirror: true,
    },
    {
      _id: 'payment',
      type: 'transfer-in',
      amount: 200,
      date: new Date(date.getTime() + 1000),
      createdAt: date,
    },
    {
      _id: 'transfer-out',
      type: 'transfer-out',
      amount: 50,
      date: new Date(date.getTime() + 2000),
      createdAt: date,
    },
  ];

  const balances = calculateAccountTransactionBalances(
    { type: 'CREDIT_CARD', openingBalance: 0 },
    history,
    [],
  );

  assert.equal(balances.get('purchase'), 500);
  assert.equal(balances.get('payment'), 300);
  assert.equal(balances.get('transfer-out'), 350);
});

test('investment account transactions update its own asset balance', () => {
  const date = new Date('2026-03-01T12:00:00Z');
  const history = [
    { _id: 'income', type: 'income', amount: 300, date, createdAt: date },
    {
      _id: 'expense',
      type: 'expense',
      amount: 40,
      date: new Date(date.getTime() + 1000),
      createdAt: date,
    },
  ];

  const balances = calculateAccountTransactionBalances(
    { type: 'INVESTMENTS', openingBalance: 1000 },
    history,
    [],
  );

  assert.equal(balances.get('income'), 1300);
  assert.equal(balances.get('expense'), 1260);
});

test('paired transfer entries preserve the combined balance across accounts', () => {
  const date = new Date('2026-02-01T12:00:00Z');
  const transferOut = {
    _id: 'transfer-out',
    type: 'transfer-out',
    amount: 250,
    date,
    createdAt: date,
  };
  const transferIn = {
    _id: 'transfer-in',
    type: 'transfer-in',
    amount: 250,
    date,
    createdAt: date,
  };

  const source = calculateAccountTransactionBalances(
    { type: 'BANK', openingBalance: 1000 },
    [transferOut],
    [],
  );
  const destination = calculateAccountTransactionBalances(
    { type: 'BANK', openingBalance: 100 },
    [transferIn],
    [],
  );

  assert.equal(source.get('transfer-out'), 750);
  assert.equal(destination.get('transfer-in'), 350);
  assert.equal(source.get('transfer-out') + destination.get('transfer-in'), 1100);
});
