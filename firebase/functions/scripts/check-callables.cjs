const assert = require('node:assert/strict');
const base = 'https://asia-south1-prize24v3.cloudfunctions.net';
(async () => {
  const names = ['readiness', 'identitySession', 'identityAction', 'identityDirectory'];
  if (process.argv.includes('--include-catalog')) names.push('catalogAction', 'catalogDirectory');
  if (process.argv.includes('--include-checkins')) names.push('checkInAction', 'loyaltyDirectory');
  if (process.argv.includes('--include-gifts')) names.push('giftAction', 'giftDirectory');
  if (process.argv.includes('--include-messaging')) names.push('followerAction', 'followerDirectory', 'auditDirectory', 'auditExport');
  for (const name of names) {
    const response = await fetch(`${base}/${name}`, {
      method: 'POST', headers: {'Content-Type': 'application/json'},
      body: JSON.stringify({data:{}}), signal: AbortSignal.timeout(30000),
    });
    const data = await response.json();
    assert.equal(response.status, 401, `${name} must reject unauthenticated requests`);
    assert.equal(data.error?.status, 'UNAUTHENTICATED');
    console.log(`${name}: unauthenticated request rejected`);
  }
  const token = process.env.P24_SMOKE_ID_TOKEN;
  if (token) {
    const response = await fetch(`${base}/readiness`, {
      method: 'POST', headers: {'Content-Type': 'application/json', Authorization: `Bearer ${token}`},
      body: JSON.stringify({data:{}}), signal: AbortSignal.timeout(30000),
    });
    assert.equal(response.status, 200, 'Authenticated readiness failed');
    assert.deepEqual((await response.json()).result, {status:'ok',apiVersion:1});
    console.log('Authenticated readiness passed');
  } else {
    console.log('Authenticated readiness pending a real Firebase sign-in token.');
  }
})().catch(error => { console.error(error.message); process.exitCode=1; });
