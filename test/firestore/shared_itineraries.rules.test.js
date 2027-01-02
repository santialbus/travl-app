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
  collection,
  deleteDoc,
  doc,
  getDoc,
  getDocs,
  setDoc,
  updateDoc,
  writeBatch,
} from 'firebase/firestore';

const __dirname = dirname(fileURLToPath(import.meta.url));
const PROJECT_ID = 'travl-rules-test';
const SHARE_ID = 'abcdefghijklmnopqrstuv';

let testEnv;

function authedDb(uid, email) {
  return testEnv.authenticatedContext(uid, { email }).firestore();
}

function publicCopy(overrides = {}) {
  return {
    name: 'Lisbon weekend',
    destination: 'Lisbon',
    startDate: new Date('2026-06-01T00:00:00.000Z'),
    endDate: new Date('2026-06-03T00:00:00.000Z'),
    days: [],
    updatedAt: new Date('2026-06-01T12:00:00.000Z'),
    ...overrides,
  };
}

async function seedTrip() {
  await testEnv.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore();
    await setDoc(doc(db, 'trips', 'trip-1'), {
      id: 'trip-1',
      name: 'Lisbon weekend',
      destination: 'Lisbon',
      ownerId: 'owner-1',
      memberIds: ['owner-1', 'cohost-1'],
      members: [
        { userId: 'owner-1', role: 'host' },
        { userId: 'cohost-1', role: 'cohost' },
      ],
      inviteCode: 'TRVL-SECRET99',
    });
  });
}

async function seedPublishedShare() {
  await seedTrip();
  await testEnv.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore();
    await setDoc(doc(db, 'tripShares', SHARE_ID), {
      tripId: 'trip-1',
      ownerId: 'owner-1',
      updatedAt: new Date(),
    });
    await setDoc(doc(db, 'sharedItineraries', SHARE_ID), publicCopy());
  });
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

describe('shared itinerary rules', () => {
  test('anonymous get is allowed', async () => {
    await seedPublishedShare();
    const db = testEnv.unauthenticatedContext().firestore();
    await assertSucceeds(getDoc(doc(db, 'sharedItineraries', SHARE_ID)));
  });

  test('list is forbidden even when signed in', async () => {
    await seedPublishedShare();
    const db = authedDb('owner-1', 'owner@travl.app');
    await assertFails(getDocs(collection(db, 'sharedItineraries')));
  });

  test('owner can create the public copy with the private index', async () => {
    await seedTrip();
    const db = authedDb('owner-1', 'owner@travl.app');
    const batch = writeBatch(db);
    batch.set(doc(db, 'tripShares', SHARE_ID), {
      tripId: 'trip-1',
      ownerId: 'owner-1',
      updatedAt: new Date(),
    });
    batch.set(doc(db, 'sharedItineraries', SHARE_ID), publicCopy());
    await assertSucceeds(batch.commit());
  });

  test('non-owner cannot create, update or delete the public copy', async () => {
    await seedPublishedShare();
    const stranger = authedDb('stranger-1', 'stranger@travl.app');
    const cohost = authedDb('cohost-1', 'cohost@travl.app');

    await assertFails(
      setDoc(doc(stranger, 'sharedItineraries', 'zzzzzzzzzzzzzzzzzzzzzz'), publicCopy()),
    );
    await assertFails(
      updateDoc(doc(cohost, 'sharedItineraries', SHARE_ID), { name: 'Hacked' }),
    );
    await assertFails(deleteDoc(doc(stranger, 'sharedItineraries', SHARE_ID)));
  });

  test('payload with inviteCode is rejected', async () => {
    await seedTrip();
    const db = authedDb('owner-1', 'owner@travl.app');
    const batch = writeBatch(db);
    batch.set(doc(db, 'tripShares', SHARE_ID), {
      tripId: 'trip-1',
      ownerId: 'owner-1',
      updatedAt: new Date(),
    });
    batch.set(
      doc(db, 'sharedItineraries', SHARE_ID),
      publicCopy({ inviteCode: 'TRVL-SECRET99' }),
    );
    await assertFails(batch.commit());
  });

  test('saved itineraries are readable and writable only by their owner', async () => {
    const owner = authedDb('user-1', 'ada@travl.app');
    const other = authedDb('user-2', 'quinn@travl.app');
    const saved = {
      shareId: SHARE_ID,
      savedAt: new Date(),
      name: 'Lisbon weekend',
      destination: 'Lisbon',
    };

    await assertSucceeds(
      setDoc(doc(owner, 'users', 'user-1', 'savedItineraries', SHARE_ID), saved),
    );
    await assertSucceeds(
      getDocs(collection(owner, 'users', 'user-1', 'savedItineraries')),
    );
    await assertFails(
      setDoc(doc(other, 'users', 'user-1', 'savedItineraries', SHARE_ID), saved),
    );
    await assertFails(
      getDocs(collection(other, 'users', 'user-1', 'savedItineraries')),
    );
    await assertFails(
      getDoc(doc(other, 'users', 'user-1', 'savedItineraries', SHARE_ID)),
    );
  });
});
