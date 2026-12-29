// Tests the Firestore and Storage rules in the local emulator. Needs Node, Java and the Firebase CLI.
// Run it from this folder:
//   firebase emulators:exec --config firebase.rules-test.json --only firestore,storage --project demo-chat "node rules_test.mjs"
import assert from 'node:assert/strict';

const root = 'projects/demo-chat/databases/(default)/documents';
const url = `http://127.0.0.1:18080/v1/${root}`;

const encode = (part) => Buffer.from(JSON.stringify(part)).toString('base64url');
// The emulator accepts unsigned tokens, and "owner" skips the rules.
const token = (user) =>
  user === 'owner'
    ? user
    : `${encode({ alg: 'none' })}.${encode({ sub: user, user_id: user, aud: 'demo-chat', iss: 'https://securetoken.google.com/demo-chat', iat: 1, exp: 9999999999 })}.`;
const headers = (user) => (user ? { authorization: `Bearer ${token(user)}` } : {});

const value = (data) => {
  if (data instanceof Date) return { timestampValue: data.toISOString() };
  if (typeof data === 'object') return { mapValue: { fields: fields(data) } };
  return { stringValue: data };
};
const fields = (data) => Object.fromEntries(Object.entries(data).map(([key, item]) => [key, value(item)]));

const set = (path, data) => ({ update: { name: `${root}/${path}`, fields: fields(data) } });
const update = (path, data) => ({ ...set(path, data), updateMask: { fieldPaths: Object.keys(data) }, currentDocument: { exists: true } });
const remove = (path) => ({ delete: `${root}/${path}` });

const isAllowed = async (response) => {
  // "Not found" means that the rules allowed the request.
  if (response.ok || response.status === 404) return true;
  assert.equal(response.status, 403, await response.text());
  return false;
};
const write = async (user, ...writes) =>
  isAllowed(await fetch(`${url}:commit`, { method: 'POST', headers: headers(user), body: JSON.stringify({ writes }) }));
const read = async (user, path) => isAllowed(await fetch(`${url}/${path}`, { headers: headers(user) }));

const bucket = 'http://127.0.0.1:19199/v0/b/demo-chat.appspot.com/o';
const file = (path) => `${bucket}/${encodeURIComponent(path)}`;
const upload = async (user, path) =>
  isAllowed(await fetch(`${bucket}?name=${encodeURIComponent(path)}`, { method: 'POST', headers: { ...headers(user), 'content-type': 'image/png' }, body: 'x' }));
const open = async (user, path) => isAllowed(await fetch(`${file(path)}?alt=media`, { headers: headers(user) }));
const list = async (user, path) => isAllowed(await fetch(`${bucket}?prefix=${encodeURIComponent(path)}&delimiter=%2F`, { headers: headers(user) }));
const erase = async (user, path) => isAllowed(await fetch(file(path), { method: 'DELETE', headers: headers(user) }));

let failures = 0;
const check = async (expected, name, result) => {
  const isPassed = (await result) === expected;
  if (!isPassed) failures++;
  console.log(`${isPassed ? 'ok  ' : 'FAIL'} ${expected ? 'allows' : 'denies'} ${name}`);
};
const allows = (name, result) => check(true, name, result);
const denies = (name, result) => check(false, name, result);

const participant = (status = 'member') => ({ membership_status: status, pin_status: 'unpinned', mute_status: 'unmuted', typing_status: 'typed' });
const message = (sentBy, text = 'Hi') => ({ message: text, sentBy, createdAt: new Date(), update_at: new Date(), status: 'delivered', message_type: 'text' });
const chat = (creator, type = 'group') => ({ chat_room_type: type, chat_room_create_by: creator });

// Alice created the chat, Bob is a member, Mal was removed, Lee left and Eve was never in it.
let chats = 0;
const newChat = async () => {
  const id = `chat${++chats}`;
  const people = { alice: 'member', bob: 'member', mal: 'removed', lee: 'left' };
  await write(
    'owner',
    ...[...Object.keys(people), 'eve'].map((user) => set(`users/${user}`, { name: user })),
    set(`chats/${id}`, chat('alice')),
    ...Object.entries(people).flatMap(([user, status]) => [
      set(`chats/${id}/users/${user}`, participant(status)),
      set(`user_chats/${user}/chats/${id}`, {}),
    ]),
    set(`chats/${id}/messages/m`, message('alice')),
  );
  return id;
};

const id = await newChat();
const path = `chats/${id}`;

// Create a chat
for (const type of ['oneToOne', 'group']) {
  const created = `chats/new-${type}`;
  await denies(`a ${type} chat created in the name of another user`, write('eve', set(created, chat('alice', type))));
  await allows(`creating a ${type} chat`, write('eve', set(created, chat('eve', type))));
  await denies('others adding themselves to a new chat', write('bob', set(`${created}/users/bob`, participant())));
  await allows('the creator adding themselves', write('eve', set(`${created}/users/eve`, participant())));
  await allows('the creator adding another user', write('eve', set(`${created}/users/bob`, participant())));
}

// Send, edit and react
await allows('a member sending a message', write('bob', set(`${path}/messages/b`, message('bob'))));
await denies('sending a message as another user', write('bob', set(`${path}/messages/c`, message('alice'))));
await allows('the sender editing the text', write('alice', update(`${path}/messages/m`, { message: 'Hey', edited_at: new Date() })));
await denies('the sender changing the sender', write('alice', update(`${path}/messages/m`, { message: 'Hey', sentBy: 'bob' })));
await allows('others reacting', write('bob', update(`${path}/messages/m`, { reaction: { a: 'b' }, update: { reaction: 'bob' }, update_at: new Date() })));
await allows('others marking a message as read', write('bob', update(`${path}/messages/m`, { status: 'read', update: { status: '' } })));
// A retry sends the same message again, with a new server time.
await allows('the sender sending the same message again', write('bob', set(`${path}/messages/b`, { ...message('bob'), createdAt: new Date(Date.now() + 1000) })));
for (const change of [{ message: 'x' }, { edited_at: new Date() }, { reply_message: { message: 'x' } }, { message_type: 'image' }, { createdAt: new Date(0) }]) {
  await denies(`others changing ${Object.keys(change)[0]}`, write('bob', update(`${path}/messages/m`, change)));
}

// Users who are not members
await allows('a member reading a message', read('bob', `${path}/messages/m`));
for (const user of ['mal', 'lee', 'eve']) {
  await denies(`${user} reading a message`, read(user, `${path}/messages/m`));
  await denies(`${user} sending a message`, write(user, set(`${path}/messages/x`, message(user))));
  await denies(`${user} joining`, write(user, set(`${path}/users/${user}`, participant())));
  await denies(`${user} deleting their record`, write(user, remove(`${path}/users/${user}`)));
  await denies(`${user} changing the chat list of a member`, write(user, remove(`user_chats/bob/chats/${id}`)));
  await denies(`${user} deleting the chat`, write(user, remove(path)));
}
await denies('signed-out users changing a chat list', write(null, remove(`user_chats/bob/chats/${id}`)));

// Media
const image = `${path}/images/a.png`;
await allows('a member uploading media', upload('alice', image));
await allows('a member opening media', open('bob', image));
await allows('a member listing media', list('bob', `${path}/images/`));
for (const user of ['mal', 'lee', 'eve', null]) {
  const name = user ?? 'signed-out users';
  await denies(`${name} uploading media`, upload(user, `${path}/images/b.png`));
  await denies(`${name} opening media`, open(user, image));
  await denies(`${name} listing media`, list(user, `${path}/images/`));
  await denies(`${name} deleting media`, erase(user, image));
}
await allows('a member deleting media', erase('bob', image));
await denies('opening files outside of the chats', open('alice', 'avatars/a.png'));

// Manage the chat
await allows('a member renaming the chat', write('bob', update(path, { group_name: 'x' })));
await denies('a member changing the creator', write('bob', update(path, { chat_room_create_by: 'eve' })));
await denies('a member changing the chat type', write('bob', update(path, { chat_room_type: 'oneToOne' })));
await allows('a member pinning the chat', write('bob', update(`${path}/users/bob`, { pin_status: 'pinned' })));
await denies('a member pinning the chat for another', write('bob', update(`${path}/users/alice`, { pin_status: 'pinned' })));
await denies('a member muting the chat for another', write('bob', update(`${path}/users/alice`, { mute_status: 'muted' })));
// addUserInGroup() updates the record first, and creates it when it is not found.
await allows('a member updating the missing record of a new user', write('bob', update(`${path}/users/eve`, { membership_status: 'member' })));
await allows('a member adding a user', write('bob', set(`${path}/users/eve`, participant())));
await allows('a member adding a removed user back', write('bob', update(`${path}/users/mal`, { membership_status: 'member' })));
await allows('a member removing a user from their chat list', write('alice', remove(`user_chats/bob/chats/${id}`)));
await allows('a member removing a user', write('alice', update(`${path}/users/bob`, { membership_status: 'removed' })));
await denies('the removed user undoing it', write('bob', update(`${path}/users/bob`, { membership_status: 'member' })));
await allows('a member leaving', write('mal', update(`${path}/users/mal`, { membership_status: 'left' })));

// Delete the chat
const deleted = await newChat();
await denies('deleting one participant', write('bob', remove(`chats/${deleted}/users/mal`)));
await allows('a member deleting a message', write('bob', remove(`chats/${deleted}/messages/m`)));
await allows(
  'a member deleting the chat with its participants',
  write('bob', remove(`chats/${deleted}`), ...['alice', 'bob', 'mal', 'lee'].map((user) => remove(`chats/${deleted}/users/${user}`))),
);

// Collections outside of the chats
await write('owner', set('organizations/org/users/bob', { name: 'bob' }));
await write('eve', set('chats/org', chat('eve')));
await write('eve', set('chats/org/users/eve', participant()));
await denies('a chat giving access to another collection', read('eve', 'organizations/org/users/bob'));

console.log(failures ? `${failures} failed` : 'All passed');
process.exitCode = failures ? 1 : 0;
