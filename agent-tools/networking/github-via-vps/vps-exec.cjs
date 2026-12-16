// vps-exec.cjs — 在公网 VPS 上执行一条命令并透传标准输出、标准错误与退出码
// 用法：node vps-exec.cjs "<command>"
// 环境变量：
//   VPS_HOST  (必填) VPS IP 或域名
//   VPS_KEY   (必填) SSH Ed25519 私钥路径
//   VPS_USER  (可选) SSH 登录用户，默认 ubuntu
//   VPS_PORT  (可选) SSH 端口，默认 22

function loadSshClient() {
  try {
    return require('ssh2').Client;
  } catch (err) {
    if (err && err.code === 'MODULE_NOT_FOUND') {
      console.error('[ERROR] 缺少依赖 ssh2，请先在当前目录执行：npm install');
      process.exit(2);
    }
    throw err;
  }
}

const fs = require('fs');

function getRequiredEnv(name, placeholder) {
  const val = (process.env[name] || '').trim();
  if (!val || val === placeholder || val.startsWith('<')) {
    console.error(`[ERROR] 请先设置有效的环境变量 ${name}（不能留空或使用占位符）。`);
    process.exit(2);
  }
  return val;
}

const cmd = process.argv[2];
if (!cmd) {
  console.error('用法：node vps-exec.cjs "<command>"');
  console.error('示例：node vps-exec.cjs "curl -sI https://api.github.com"');
  process.exit(2);
}

const HOST = getRequiredEnv('VPS_HOST', '<VPS_IP>');
const KEY_PATH = getRequiredEnv('VPS_KEY', '<KEY_PATH>');
const USER = (process.env.VPS_USER || 'ubuntu').trim();
const PORT = Number(process.env.VPS_PORT || 22);

if (!Number.isInteger(PORT) || PORT <= 0 || PORT > 65535) {
  console.error(`[ERROR] 非法的 VPS_PORT：${process.env.VPS_PORT}`);
  process.exit(2);
}

if (!fs.existsSync(KEY_PATH)) {
  console.error(`[ERROR] 未找到私钥文件：${KEY_PATH}`);
  process.exit(2);
}

const Client = loadSshClient();
const KEY = fs.readFileSync(KEY_PATH);

const c = new Client();
c.on('ready', () => {
  c.exec(cmd, (err, stream) => {
    if (err) {
      console.error('[ERROR] exec failed:', err.message);
      c.end();
      process.exitCode = 1;
      return;
    }
    stream.on('data', (d) => process.stdout.write(d));
    stream.stderr.on('data', (d) => process.stderr.write(d));
    stream.on('close', (code) => {
      c.end();
      if (typeof code === 'number' && code !== 0) {
        process.exitCode = code;
      }
    });
  });
});

c.on('error', (err) => {
  console.error('[ERROR] ssh failed:', err.message);
  process.exit(1);
});

c.connect({ host: HOST, port: PORT, username: USER, privateKey: KEY, readyTimeout: 15000 });
