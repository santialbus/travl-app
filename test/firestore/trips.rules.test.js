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
  arrayUnion,
  collection,
  doc,
  getDoc,
  getDocs,
  setDoc,
  writeBatch,
} from 'firebase/firestore';

const __dirname = dirname(fileURLToPath(import.meta.url));
const PROJECT_ID = 'travl-rules-test';

let testEnv;

function authedDb(uid, email) {
  return testEnv.authenticatedContext(uid, { email }).firestore();
}

async function seedOwner(uid, { nick, email }) {
  await testEnv.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore();
    await setDoc(doc(db, 'users', uid), {
      id: uid,
      name: 'Ada',
      email,
      nickname: nick,
      tripsOwned: [],
    });
    await setDoc(doc(db, 'usernames', nick), { uid, email });
    await setDoc(doc(db, 'publicProfiles', uid), {
      name: 'Ada',
      nickname: nick,
    });
  });
}

function tripPayload({ tripId, ownerId, inviteCode }) {
  return {
    id: tripId,
    name: 'Lisbon',
    destination: 'Lisbon',
    startDate: new Date('2026-06-01'),
    endDate: new Date('2026-06-02'),
    ownerId,
    members: [{ userId: ownerId, role: 'host', joinedAt: new Date('2026-06-01') }],
    memberIds: [ownerId],
    cohostIds: [],
    inviteCode,
    coverImage: null,
    createdAt: new Date('2026-05-01'),
  };
}

function dayPayload({ dayId, tripId, dayNumber }) {
  return {
    id: dayId,
    tripId,
    date: new Date('2026-06-01'),
    title: `Day ${dayNumber}`,
    dayNumber,
  };
}

async function commitCreateBatch(db, { tripId, ownerId, inviteCode, dayIds }) {
  const batch = writeBatch(db);
  batch.set(doc(db, 'trips', tripId), tripPayload({ tripId, ownerId, inviteCode }));
  batch.set(doc(db, 'inviteCodes', inviteCode), { tripId });
  dayIds.forEach((dayId, index) => {
    batch.set(doc(db, 'days', dayId), dayPayload({
      dayId,
      tripId,
      dayNumber: index + 1,
    }));
  });
  batch.update(doc(db, 'users', ownerId), {
    tripsOwned: arrayUnion(tripId),
  });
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

describe('atomic trip create rules', () => {
  test('owner can create trip, invite code, days and tripsOwned in one batch', async () => {
    await seedOwner('user-1', { nick: 'ada', email: 'ada@travl.app' });
    const db = authedDb('user-1', 'ada@travl.app');

    await assertSucceeds(
      commitCreateBatch(db, {
        tripId: 'trip-1',
        ownerId: 'user-1',
        inviteCode: 'TRVL-ABC123',
        dayIds: ['day-1', 'day-2'],
      }),
    );
  });

  test('invite code create fails when the trip is not in the same batch', async () => {
    await seedOwner('user-1', { nick: 'ada', email: 'ada@travl.app' });
    const db = authedDb('user-1', 'ada@travl.app');

    await assertFails(
      setDoc(doc(db, 'inviteCodes', 'TRVL-ABC123'), { tripId: 'missing-trip' }),
    );
  });

  test('day create fails when the trip is not in the same batch', async () => {
    await seedOwner('user-1', { nick: 'ada', email: 'ada@travl.app' });
    const db = authedDb('user-1', 'ada@travl.app');

    await assertFails(
      setDoc(doc(db, 'days', 'day-1'), dayPayload({
        dayId: 'day-1',
        tripId: 'missing-trip',
        dayNumber: 1,
      })),
    );
  });

  test('non-member cannot create a day on someone else\'s trip', async () => {
    await seedOwner('user-1', { nick: 'ada', email: 'ada@travl.app' });
    await seedOwner('user-2', { nick: 'quinn', email: 'quinn@travl.app' });

    await testEnv.withSecurityRulesDisabled(async (context) => {
      const db = context.firestore();
      await setDoc(
        doc(db, 'trips', 'trip-1'),
        tripPayload({
          tripId: 'trip-1',
          ownerId: 'user-1',
          inviteCode: 'TRVL-ABC123',
        }),
      );
    });

    const stranger = authedDb('user-2', 'quinn@travl.app');
    await assertFails(
      setDoc(doc(stranger, 'days', 'day-1'), dayPayload({
        dayId: 'day-1',
        tripId: 'trip-1',
        dayNumber: 1,
      })),
    );
  });

  test('non-owner cannot create an invite code for another owner\'s trip', async () => {
    await seedOwner('user-1', { nick: 'ada', email: 'ada@travl.app' });
    await seedOwner('user-2', { nick: 'quinn', email: 'quinn@travl.app' });

    await testEnv.withSecurityRulesDisabled(async (context) => {
      await setDoc(
        doc(context.firestore(), 'trips', 'trip-1'),
        tripPayload({
          tripId: 'trip-1',
          ownerId: 'user-1',
          inviteCode: 'TRVL-ABC123',
        }),
      );
    });

    const stranger = authedDb('user-2', 'quinn@travl.app');
    await assertFails(
      setDoc(doc(stranger, 'inviteCodes', 'TRVL-ABC123'), { tripId: 'trip-1' }),
    );
  });

  test('signed-out users cannot get trips or invite codes', async () => {
    await testEnv.withSecurityRulesDisabled(async (context) => {
      const db = context.firestore();
      await setDoc(
        doc(db, 'trips', 'trip-1'),
        tripPayload({
          tripId: 'trip-1',
          ownerId: 'user-1',
          inviteCode: 'TRVL-ABC123',
        }),
      );
      await setDoc(doc(db, 'inviteCodes', 'TRVL-ABC123'), { tripId: 'trip-1' });
    });

    const db = testEnv.unauthenticatedContext().firestore();
    await assertFails(getDoc(doc(db, 'trips', 'trip-1')));
    await assertFails(getDoc(doc(db, 'inviteCodes', 'TRVL-ABC123')));
    await assertFails(getDocs(collection(db, 'trips')));
    await assertFails(getDocs(collection(db, 'inviteCodes')));
  });

  test('member can still add a day after the trip exists', async () => {
    await seedOwner('user-1', { nick: 'ada', email: 'ada@travl.app' });
    await testEnv.withSecurityRulesDisabled(async (context) => {
      await setDoc(
        doc(context.firestore(), 'trips', 'trip-1'),
        tripPayload({
          tripId: 'trip-1',
          ownerId: 'user-1',
          inviteCode: 'TRVL-ABC123',
        }),
      );
    });

    const db = authedDb('user-1', 'ada@travl.app');
    await assertSucceeds(
      setDoc(doc(db, 'days', 'day-3'), dayPayload({
        dayId: 'day-3',
        tripId: 'trip-1',
        dayNumber: 3,
      })),
    );
  });
});

describe('nickname rules stay unchanged', () => {
  test('owner can still claim a nick in a batch with users and publicProfiles', async () => {
    await testEnv.withSecurityRulesDisabled(async (context) => {
      await setDoc(doc(context.firestore(), 'users', 'user-1'), {
        id: 'user-1',
        name: 'Ada',
        email: 'ada@travl.app',
      });
    });

    const db = authedDb('user-1', 'ada@travl.app');
    const batch = writeBatch(db);
    batch.set(doc(db, 'usernames', 'ada'), { uid: 'user-1', email: 'ada@travl.app' });
    batch.set(doc(db, 'users', 'user-1'), { nickname: 'ada' }, { merge: true });
    batch.set(doc(db, 'publicProfiles', 'user-1'), { nickname: 'ada' }, { merge: true });
    await assertSucceeds(batch.commit());
  });

  test('usernames list stays forbidden', async () => {
    const db = authedDb('user-1', 'ada@travl.app');
    await assertFails(getDocs(collection(db, 'usernames')));
  });
});
