const { Client, GatewayIntentBits, PermissionsBitField } = require('discord.js');
const fetch = require('node-fetch');

function env(name, fallback = '') {
  return (process.env[name] || fallback).toString().trim();
}

const TOKEN = env('DISCORD_BOT_TOKEN');
const PREFIX = env('BOT_PREFIX', '!f');
const API_BASE = env('FIVEM_API_BASE');
const API_TOKEN = env('FIVEM_API_TOKEN');
const ALLOWED_ROLE_ID = env('BOT_ALLOWED_ROLE_ID');
const ALLOWED_USER_IDS = env('BOT_ALLOWED_USER_IDS')
  .split(',')
  .map((v) => v.trim())
  .filter(Boolean);

if (!TOKEN || !API_BASE || !API_TOKEN) {
  console.error('[HH_DISCORD_BRIDGE_BOT] Missing required env vars.');
  console.error('Required: DISCORD_BOT_TOKEN, FIVEM_API_BASE, FIVEM_API_TOKEN');
  process.exit(1);
}

const client = new Client({
  intents: [
    GatewayIntentBits.Guilds,
    GatewayIntentBits.GuildMessages,
    GatewayIntentBits.MessageContent
  ]
});

function isUserAllowed(msg) {
  if (msg.author.bot) return false;

  if (ALLOWED_USER_IDS.length > 0 && !ALLOWED_USER_IDS.includes(msg.author.id)) {
    return false;
  }

  if (ALLOWED_ROLE_ID) {
    if (!msg.member || !msg.member.roles || !msg.member.roles.cache.has(ALLOWED_ROLE_ID)) {
      return false;
    }
  }

  if (ALLOWED_USER_IDS.length === 0 && !ALLOWED_ROLE_ID) {
    return msg.member && msg.member.permissions.has(PermissionsBitField.Flags.Administrator);
  }

  return true;
}

async function callFiveM(route, params) {
  const qs = new URLSearchParams(params);
  const url = `${API_BASE}${route}?${qs.toString()}`;
  const resp = await fetch(url, { method: 'GET' });
  const text = await resp.text();

  let json;
  try {
    json = JSON.parse(text);
  } catch {
    json = { ok: false, error: 'invalid_json', raw: text };
  }

  return json;
}

function formatPlayers(list) {
  if (!Array.isArray(list) || list.length === 0) {
    return 'No players online.';
  }
  return list
    .slice(0, 30)
    .map((p) => `ID ${p.id} | ${p.name} | ${p.ping}ms`)
    .join('\n');
}

function helpText() {
  return [
    `\`${PREFIX}help\` - show commands`,
    `\`${PREFIX}status\` - server status`,
    `\`${PREFIX}players\` - online players`,
    `\`${PREFIX}announce <message>\` - global announce`,
    `\`${PREFIX}kick <id> [reason]\` - kick player`,
    `\`${PREFIX}exec <server command>\` - execute allowlisted server command`
  ].join('\n');
}

client.once('ready', () => {
  console.log(`[HH_DISCORD_BRIDGE_BOT] Logged in as ${client.user.tag}`);
});

client.on('messageCreate', async (msg) => {
  if (!msg.content.startsWith(PREFIX)) return;

  const content = msg.content.slice(PREFIX.length).trim();
  const parts = content.split(/\s+/);
  const command = (parts.shift() || '').toLowerCase();

  if (!command) return;

  if (!isUserAllowed(msg)) {
    await msg.reply('You are not allowed to use this bot command.');
    return;
  }

  try {
    if (command === 'help') {
      await msg.reply(helpText());
      return;
    }

    if (command === 'status') {
      const res = await callFiveM('/status', {
        token: API_TOKEN,
        discord_id: msg.author.id
      });

      if (!res.ok) {
        await msg.reply(`Status failed: ${res.error || 'unknown_error'}`);
        return;
      }

      const data = res.data || {};
      const uptime = Number(data.uptimeSeconds || 0);
      const h = Math.floor(uptime / 3600);
      const m = Math.floor((uptime % 3600) / 60);
      const s = uptime % 60;

      await msg.reply(`Online: **${data.onlineCount || 0}** | Uptime: **${h}h ${m}m ${s}s**`);
      return;
    }

    if (command === 'players') {
      const res = await callFiveM('/command', {
        token: API_TOKEN,
        discord_id: msg.author.id,
        cmd: 'players'
      });

      if (!res.ok) {
        await msg.reply(`Players failed: ${res.error || 'unknown_error'}`);
        return;
      }

      const data = res.data || {};
      const lines = formatPlayers(data.players || []);
      await msg.reply(`Online: **${data.onlineCount || 0}**\n\n${lines}`);
      return;
    }

    if (command === 'announce') {
      const message = content.slice('announce'.length).trim();
      if (!message) {
        await msg.reply(`Usage: ${PREFIX}announce <message>`);
        return;
      }

      const res = await callFiveM('/command', {
        token: API_TOKEN,
        discord_id: msg.author.id,
        cmd: 'announce',
        msg: message
      });

      if (!res.ok) {
        await msg.reply(`Announce failed: ${res.error || 'unknown_error'}`);
        return;
      }

      await msg.reply('Announcement sent.');
      return;
    }

    if (command === 'kick') {
      const id = parts.shift();
      if (!id) {
        await msg.reply(`Usage: ${PREFIX}kick <id> [reason]`);
        return;
      }

      const reason = parts.join(' ').trim();
      const res = await callFiveM('/command', {
        token: API_TOKEN,
        discord_id: msg.author.id,
        cmd: 'kick',
        id,
        reason
      });

      if (!res.ok) {
        await msg.reply(`Kick failed: ${res.error || 'unknown_error'}`);
        return;
      }

      const kicked = res.data || {};
      await msg.reply(`Kicked **${kicked.name || 'player'}** (ID ${kicked.kicked || id}).`);
      return;
    }

    if (command === 'exec') {
      const raw = content.slice('exec'.length).trim();
      if (!raw) {
        await msg.reply(`Usage: ${PREFIX}exec <server command>`);
        return;
      }

      const res = await callFiveM('/command', {
        token: API_TOKEN,
        discord_id: msg.author.id,
        cmd: 'exec',
        raw
      });

      if (!res.ok) {
        await msg.reply(`Exec failed: ${res.error || 'unknown_error'}`);
        return;
      }

      await msg.reply(`Executed: \`${raw}\``);
      return;
    }

    await msg.reply(`Unknown command. Use ${PREFIX}help`);
  } catch (err) {
    console.error('[HH_DISCORD_BRIDGE_BOT] command error', err);
    await msg.reply('Command failed due to bot error.');
  }
});

client.login(TOKEN);
