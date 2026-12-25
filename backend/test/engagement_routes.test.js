import test from 'node:test';
import assert from 'node:assert/strict';

import { mondayOfWeek, utcDate } from '../src/engagement_calendar.js';

test('UTC day key does not depend on the device timezone', () => {
  const date = new Date('2026-12-24T23:30:00-05:00');
  assert.equal(utcDate(date), '2026-12-25');
});

test('weekly period starts on Monday in UTC', () => {
  assert.equal(mondayOfWeek('2026-12-24'), '2026-12-21');
  assert.equal(mondayOfWeek('2026-12-21'), '2026-12-21');
  assert.equal(mondayOfWeek('2026-12-20'), '2026-12-14');
});
