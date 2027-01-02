import { readFileSync } from 'node:fs';
import { dirname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { after, before, beforeEach, describe, test } from 'node:test';
import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from '@firebase/rules-unit-testing';
import {
  deleteDoc,
  doc,
  getDoc,
  getDocs,
  collection,
  setDoc,
  updateDoc,
  writeBatch,
} from 'firebase/firestore';

const __dirname = dirname(fileURLToPath(import.meta.url));
const PROJECT_ID = 'travl-rules-test';

let testEnv;

function authedDb(uid, email) {
  return testEnv.authenticatedContext(uid, { email }).firestore();
}

async function seedUser(uid, data = {}) {
  await testEnv.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore();
    await setDoc(doc(db, 'users', uid), {
      id: uid,
      name: 'Ada',
      email: `${uid}@travl.app`,
      ...data,
    });
  });
}

async function claimNick(db, { uid, email, nick }) {
  const batch = writeBatch(db);
  batch.set(doc(db, 'usernames', nick), { uid, email });
  batch.set(doc(db, 'users', uid), { nickname: nick }, { merge: true });
  batch.set(doc(db, 'publicProfiles', uid), { nickname: nick }, { merge: true });
  await batch.commit();
}

before(async () => {
  testEnv = await initializeTestEnvironment({
    projectId: PROJECT_ID,
    firestore: {
      rules: readFileSync(resolve(__dirname, '../../firestore.rules'), 'utf8'),
      host: '127.0.0.1',
      port: 8080,
    },
  });
});

beforeEach(async () => {
  await testEnv.clearFirestore();
});

after(async () => {
  await testEnv.cleanup();
});

describe('usernames rules', () => {
  test('unauthenticated get is allowed', async () => {
    await testEnv.withSecurityRulesDisabled(async (context) => {
      await setDoc(doc(context.firestore(), 'usernames', 'ada'), {
        uid: 'user-1',
        email: 'ada@travl.app',
      });
    });

    const db = testEnv.unauthenticatedContext().firestore();
    await assertSucceeds(getDoc(doc(db, 'usernames', 'ada')));
  });

  test('list is denied even when signed in', async () => {
    const db = authedDb('user-1', 'ada@travl.app');
    await assertFails(getDocs(collection(db, 'usernames')));
  });

  test('owner can claim a nick with own uid and auth email', async () => {
    await seedUser('user-1', { email: 'ada@travl.app' });
    const db = authedDb('user-1', 'ada@travl.app');
    await assertSucceeds(
      claimNick(db, { uid: 'user-1', email: 'ada@travl.app', nick: 'ada' }),
    );
  });

  test('cannot claim a nick with another uid', async () => {
    await seedUser('user-1', { email: 'ada@travl.app' });
    const db = authedDb('user-1', 'ada@travl.app');
    await assertFails(
      setDoc(doc(db, 'usernames', 'ada'), {
        uid: 'user-2',
        email: 'ada@travl.app',
      }),
    );
  });

  test('cannot claim a nick with another email', async () => {
    await seedUser('user-1', { email: 'ada@travl.app' });
    const db = authedDb('user-1', 'ada@travl.app');
    await assertFails(
      setDoc(doc(db, 'usernames', 'ada'), {
        uid: 'user-1',
        email: 'other@travl.app',
      }),
    );
  });

  test('cannot delete someone else\'s nick', async () => {
    await testEnv.withSecurityRulesDisabled(async (context) => {
      const db = context.firestore();
      await setDoc(doc(db, 'users', 'user-2'), {
        id: 'user-2',
        nickname: 'quinn',
      });
      await setDoc(doc(db, 'usernames', 'quinn'), {
        uid: 'user-2',
        email: 'quinn@travl.app',
      });
    });

    const db = authedDb('user-1', 'ada@travl.app');
    await assertFails(deleteDoc(doc(db, 'usernames', 'quinn')));
  });

  test('cannot update a username document', async () => {
    await seedUser('user-1', { email: 'ada@travl.app', nickname: 'ada' });
    await testEnv.withSecurityRulesDisabled(async (context) => {
      await setDoc(doc(context.firestore(), 'usernames', 'ada'), {
        uid: 'user-1',
        email: 'ada@travl.app',
      });
    });

    const db = authedDb('user-1', 'ada@travl.app');
    await assertFails(
      updateDoc(doc(db, 'usernames', 'ada'), { email: 'new@travl.app' }),
    );
  });

  test('rejects invalid or reserved nick ids', async () => {
    await seedUser('user-1', { email: 'ada@travl.app' });
    const db = authedDb('user-1', 'ada@travl.app');
    await assertFails(
      claimNick(db, { uid: 'user-1', email: 'ada@travl.app', nick: 'Admin' }),
    );
    await assertFails(
      claimNick(db, { uid: 'user-1', email: 'ada@travl.app', nick: 'admin' }),
    );
    await assertFails(
      claimNick(db, { uid: 'user-1', email: 'ada@travl.app', nick: 'ab' }),
    );
  });
});
