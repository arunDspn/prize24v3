const { test } = require('node:test');
const assert = require('node:assert/strict');
const { nextMilestoneVisit } = require('../lib/milestones');

test('lowering seven to two at five cumulative visits makes the next eligible visit the target', () => {
  assert.equal(nextMilestoneVisit({ visits: 7, revision: 1 }, 5, false), 7);
  assert.equal(nextMilestoneVisit({ visits: 2, revision: 2 }, 5, false), 6);
  assert.equal(nextMilestoneVisit({ visits: 2, revision: 2 }, 4, false), 5);
});

test('raising and lowering future thresholds retain cumulative progress; earned stable milestones stay earned', () => {
  assert.equal(nextMilestoneVisit({ visits: 10, revision: 2 }, 5, false), 10);
  assert.equal(nextMilestoneVisit({ visits: 6, revision: 2 }, 5, false), 6);
  assert.equal(nextMilestoneVisit({ visits: 2, revision: 2 }, 5, true), null);
  assert.equal(nextMilestoneVisit({ visits: 2, revision: 3 }, 0, false), 2);
});

test('milestone target rejects invalid or overflowing progress rather than resetting it', () => {
  for (const progress of [-1, 0.5, Number.MAX_SAFE_INTEGER]) {
    assert.throws(() => nextMilestoneVisit({ visits: 2, revision: 1 }, progress, false), RangeError);
  }
});
