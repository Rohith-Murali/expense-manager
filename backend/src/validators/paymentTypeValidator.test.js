import assert from 'node:assert/strict';
import test from 'node:test';

import { createSchema, updateSchema } from './paymentTypeValidator.js';

test('payment type create and update accept optional hex colors', () => {
  assert.equal(
    createSchema.safeParse({
      name: 'UPI',
      type: 'expense',
      color: '#00C99A',
    }).success,
    true,
  );
  assert.equal(updateSchema.safeParse({ color: '#8B5CF6' }).success, true);
  assert.equal(
    createSchema.safeParse({
      name: 'UPI',
      type: 'expense',
      color: 'green',
    }).success,
    false,
  );
});
