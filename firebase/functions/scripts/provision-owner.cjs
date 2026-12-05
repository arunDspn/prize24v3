// Trusted operator only: uses ADC/IAM, never a public callable or service key in Git.
const { initializeApp, applicationDefault } = require('firebase-admin/app');
const { getAuth } = require('firebase-admin/auth');
const { IdentityService } = require('../lib/identity');
const { FirestoreStore } = require('../lib/store');

async function main() {
  const [project, deployment, uid, operator, reason, requestId] = process.argv.slice(2);
  if (project !== 'prize24v3' || deployment !== 'p24-development' || !uid || !operator || !reason || !requestId) {
    throw new Error('Usage: node scripts/provision-owner.cjs prize24v3 p24-development UID OPERATOR REASON REQUEST_ID');
  }
  initializeApp({ credential: applicationDefault(), projectId: project });
  const user = await getAuth().getUser(uid);
  if (user.disabled || !user.providerData.some(p => ['google.com', 'apple.com'].includes(p.providerId))) {
    throw new Error('Owner must have an enabled Google/Apple Firebase identity.');
  }
  const result = await new IdentityService(new FirestoreStore(), deployment).provisionOwner(uid, operator, reason, requestId);
  console.log(JSON.stringify(result));
}
main().catch(error => { console.error(error.message); process.exitCode = 1; });
