// Uso:  npm install firebase-admin
//       export GOOGLE_APPLICATION_CREDENTIALS=/ruta/clave-servicio.json
//       node tool/migrate_security.js           (simulación)
//       node tool/migrate_security.js --apply   (escribe)
const { initializeApp, applicationDefault } = require('firebase-admin/app');
const { getFirestore } = require('firebase-admin/firestore');

initializeApp({ credential: applicationDefault() });
const db = getFirestore();
const apply = process.argv.includes('--apply');

async function main() {
  const writer = db.bulkWriter();
  const write = (ref, data) => {
    console.log(apply ? 'write' : 'dry-run', ref.path);
    if (apply) writer.set(ref, data, { merge: true });
  };

  const codes = new Set();
  for (const doc of (await db.collection('trips').get()).docs) {
    const { members = [], inviteCode } = doc.data();
    write(doc.ref, { memberIds: members.map((m) => m.userId) });
    if (!inviteCode) continue;
    if (codes.has(inviteCode)) console.warn('CODIGO REPETIDO', inviteCode, doc.id);
    codes.add(inviteCode);
    write(db.collection('inviteCodes').doc(inviteCode), { tripId: doc.id });
  }

  for (const doc of (await db.collection('users').get()).docs) {
    const { name, avatar } = doc.data();
    write(db.collection('publicProfiles').doc(doc.id), {
      name: name || 'Unknown',
      ...(avatar ? { avatar } : {}),
    });
  }
  await writer.close();
}

main().catch((e) => {
  console.error(e);
  process.exit(1);
});