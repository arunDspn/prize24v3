/** India-only deployment; eligible visits remain cumulative, never reset by edits. */
export interface MilestoneTerms {
  visits: number;
  revision: number;
}

/**
 * Target for an unearned stable milestone at the customer's current progress.
 * Called before the next credited visit. Configuration edits never issue rewards.
 * Phase 4 must evaluate this with current terms/progress in its check-in transaction.
 */
export function nextMilestoneVisit(terms: MilestoneTerms, creditedVisits: number, alreadyEarned: boolean): number | null {
  if (!Number.isSafeInteger(terms.visits) || terms.visits < 1 ||
      !Number.isSafeInteger(terms.revision) || terms.revision < 1 ||
      !Number.isSafeInteger(creditedVisits) || creditedVisits < 0 || creditedVisits >= Number.MAX_SAFE_INTEGER) {
    throw new RangeError("Invalid milestone progress.");
  }
  return alreadyEarned ? null : Math.max(terms.visits, creditedVisits + 1);
}
