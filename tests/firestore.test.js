import assert from "node:assert/strict";
import { execFileSync } from "node:child_process";
import { readFileSync } from "node:fs";
import { after, before, test } from "node:test";
import { fileURLToPath } from "node:url";
import { assertFails, assertSucceeds, initializeTestEnvironment } from "@firebase/rules-unit-testing";
import { arrayRemove, arrayUnion, collection, doc, getDoc, getDocs, setDoc } from "firebase/firestore";

const path = (relative) => fileURLToPath(new URL(relative, import.meta.url));
const projectId = "demo-landmarks";
let env, guest, anna;

before(async () => {
  env = await initializeTestEnvironment({
    projectId,
    firestore: { rules: readFileSync(path("../firestore.rules"), "utf8") },
  });
  guest = env.unauthenticatedContext().firestore();
  anna = env.authenticatedContext("anna").firestore();
});
after(() => env.cleanup());

for (const name of ["landmarks", "itineraries"]) {
  test(`${name}: tutti leggono, nessuno scrive`, async () => {
    await assertSucceeds(getDocs(collection(guest, name)));
    await assertFails(setDoc(doc(anna, name, "1"), { name: "x" }));
  });
}

for (const name of ["profiles", "favorites"]) {
  test(`${name}: solo il proprietario`, async () => {
    await assertSucceeds(setDoc(doc(anna, name, "anna"), { x: 1 }));
    await assertSucceeds(getDoc(doc(anna, name, "anna")));
    await assertFails(getDoc(doc(anna, name, "bruno")));
    await assertFails(setDoc(doc(anna, name, "bruno"), { x: 1 }));
    await assertFails(getDoc(doc(guest, name, "anna")));
  });
}

test("le altre raccolte sono chiuse", async () => {
  await assertFails(getDoc(doc(anna, "altro", "anna")));
});

test("preferiti e visitati si aggiornano senza cancellarsi", async () => {
  const places = doc(anna, "favorites", "anna");
  await setDoc(places, { ids: [1, 2] });
  await setDoc(places, { visited: arrayUnion(5) }, { merge: true });
  await setDoc(places, { ids: arrayRemove(1) }, { merge: true });
  assert.deepEqual((await getDoc(places)).data(), { ids: [2], visited: [5] });
});

test("lo script carica tutto e al secondo giro non cambia nulla", async () => {
  const upload = (...args) =>
    execFileSync("python3", [path("../scripts/upload_landmarks.py"), "--project", projectId, ...args], { encoding: "utf8" });
  assert.match(upload(), /Nessuna modifica fatta/);
  assert.match(upload("--apply"), /Fatto\./);
  assert.doesNotMatch(upload(), /[1-9]\d* da scrivere/);
  const count = (file) => JSON.parse(readFileSync(path(file), "utf8")).length;
  assert.equal((await getDocs(collection(guest, "landmarks"))).size, count("../Landmarks/Resources/landmarkData.json"));
  assert.equal((await getDocs(collection(guest, "itineraries"))).size, count("../scripts/itineraryData.json"));
});
