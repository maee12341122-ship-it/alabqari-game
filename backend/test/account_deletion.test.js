import test from 'node:test';
import assert from 'node:assert/strict';
import { once } from 'node:events';
import { createApp } from '../src/app.js';

async function withServer(supabase, run) {
  const server = createApp({ supabase, allowedOrigins: ['https://game.example'] }).listen(0);
  await once(server, 'listening');
  const address = server.address();
  try {
    await run(`http://127.0.0.1:${address.port}`);
  } finally {
    server.close();
    await once(server, 'close');
  }
}

const freshToken = `header.${Buffer.from(JSON.stringify({ auth_time: Math.floor(Date.now() / 1000) })).toString('base64url')}.signature`;
const staleToken = `header.${Buffer.from(JSON.stringify({ auth_time: Math.floor(Date.now() / 1000) - 3600 })).toString('base64url')}.signature`;

function fakeSupabase({ user = { id: 'user-1', email: 'player@example.com', email_confirmed_at: '2026-12-26T00:00:00Z' }, membership = null, activeOwners = 1 } = {}) {
  const state = { auditEntries: [], deletedUsers: [] };
  return {
    state,
    auth: {
      getUser: async (token) => [freshToken, staleToken].includes(token)
        ? { data: { user }, error: null }
        : { data: { user: null }, error: new Error('invalid_token') },
      admin: {
        deleteUser: async (id) => {
          state.deletedUsers.push(id);
          return { data: { user: { id } }, error: null };
        },
      },
    },
    from(table) {
      const query = {
        filters: {},
        head: false,
        select(_columns, options = {}) {
          this.head = options.head === true;
          return this;
        },
        eq(column, value) {
          this.filters[column] = value;
          return this;
        },
        async maybeSingle() {
          return { data: table === 'admin_members' ? membership : null, error: null };
        },
        async insert(row) {
          if (table === 'admin_audit_logs') state.auditEntries.push(row);
          return { data: null, error: null };
        },
        then(resolve, reject) {
          return Promise.resolve({ count: activeOwners, error: null }).then(resolve, reject);
        },
      };
      return query;
    },
  };
}

test('account deletion requires an authenticated bearer token', async () => {
  const supabase = fakeSupabase();
  await withServer(supabase, async (baseUrl) => {
    const response = await fetch(`${baseUrl}/api/v1/account`, { method: 'DELETE' });
    assert.equal(response.status, 401);
    assert.deepEqual(supabase.state.deletedUsers, []);
  });
});

test('account deletion refuses an unverified email session', async () => {
  const supabase = fakeSupabase({ user: { id: 'user-1', email: 'player@example.com', email_confirmed_at: null } });
  await withServer(supabase, async (baseUrl) => {
    const response = await fetch(`${baseUrl}/api/v1/account`, {
      method: 'DELETE',
      headers: { Authorization: `Bearer ${freshToken}` },
    });
    assert.equal(response.status, 403);
    assert.deepEqual(await response.json(), { error: 'email_verification_required' });
    assert.deepEqual(supabase.state.deletedUsers, []);
  });
});

test('account deletion requires a recent OTP authentication event', async () => {
  const supabase = fakeSupabase();
  await withServer(supabase, async (baseUrl) => {
    const response = await fetch(`${baseUrl}/api/v1/account`, {
      method: 'DELETE',
      headers: { Authorization: `Bearer ${staleToken}` },
    });
    assert.equal(response.status, 401);
    assert.deepEqual(await response.json(), { error: 'recent_authentication_required' });
    assert.deepEqual(supabase.state.deletedUsers, []);
  });
});

test('the final active owner cannot delete their account', async () => {
  const supabase = fakeSupabase({ membership: { role: 'owner', is_active: true }, activeOwners: 1 });
  await withServer(supabase, async (baseUrl) => {
    const response = await fetch(`${baseUrl}/api/v1/account`, {
      method: 'DELETE',
      headers: { Authorization: `Bearer ${freshToken}` },
    });
    assert.equal(response.status, 409);
    assert.deepEqual(await response.json(), { error: 'transfer_owner_role_before_deleting_account' });
    assert.deepEqual(supabase.state.deletedUsers, []);
    assert.deepEqual(supabase.state.auditEntries, []);
  });
});

test('verified account deletion writes an audit entry and removes the Auth user', async () => {
  const supabase = fakeSupabase();
  await withServer(supabase, async (baseUrl) => {
    const response = await fetch(`${baseUrl}/api/v1/account`, {
      method: 'DELETE',
      headers: { Authorization: `Bearer ${freshToken}` },
    });
    assert.equal(response.status, 204);
    assert.deepEqual(supabase.state.deletedUsers, ['user-1']);
    assert.equal(supabase.state.auditEntries.length, 1);
    assert.equal(supabase.state.auditEntries[0].action, 'account.self_delete_requested');
  });
});

test('CORS preflight advertises the DELETE method for the account page', async () => {
  const supabase = fakeSupabase();
  await withServer(supabase, async (baseUrl) => {
    const response = await fetch(`${baseUrl}/api/v1/account`, {
      method: 'OPTIONS',
      headers: { Origin: 'https://game.example', 'Access-Control-Request-Method': 'DELETE' },
    });
    assert.equal(response.status, 204);
    assert.match(response.headers.get('access-control-allow-methods') ?? '', /DELETE/);
  });
});
