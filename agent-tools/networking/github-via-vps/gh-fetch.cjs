// gh-fetch.cjs — 通过公网 VPS 中转拉取 GitHub Release 资产并 SFTP 传回本机
// 用法：node gh-fetch.cjs <owner/repo> <资产文件名关键词> <本地保存路径>
// 环境变量：
//   VPS_HOST  (必填) VPS IP 或域名，例如 jump.example.com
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

const REPO = process.argv[2];
const MATCH = process.argv[3];
const OUT = process.argv[4];

if (!REPO || !MATCH || !OUT) {
  console.error('用法：node gh-fetch.cjs <owner/repo> <资产文件名关键词> <本地保存路径>');
  console.error('示例：node gh-fetch.cjs nilaoda/BBDown win-x64.zip bbdown.zip');
  process.exit(2);
}

if (!/^[A-Za-z0-9_.-]+\/[A-Za-z0-9_.-]+$/.test(REPO)) {
  console.error(`[ERROR] 非法的仓库名格式：${REPO}（应为 owner/repo）`);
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
const safeMatch = MATCH.replace(/'/g, "'\\''");
const remoteTmp = `/tmp/gh-fetch-${Date.now()}-${process.pid}.bin`;

const c = new Client();
c.on('ready', () => {
  const cmd = `set -euo pipefail
url=$(curl -sS -m 20 -H "Accept: application/vnd.github+json" https://api.github.com/repos/${REPO}/releases/latest \\
  | grep -o '"browser_download_url": *"[^"]*"' \\
  | sed 's/.*"browser_download_url": *"//; s/"$//' \\
  | grep -Fi -- '${safeMatch}' | head -1 || true)
if [ -z "$url" ]; then
  echo "NOASSET: 未匹配到包含关键词 '${safeMatch}' 的 Release 资产" >&2
  exit 3
fi
echo "asset: $url"
curl -sS -fL -m 180 -o '${remoteTmp}' "$url"
ls -l -- '${remoteTmp}'`;

  c.exec(cmd, (err, stream) => {
    if (err) {
      console.error('[ERROR] exec failed:', err.message);
      c.end();
      process.exitCode = 1;
      return;
    }
    let out = '';
    let errOut = '';
    stream.on('data', (d) => { out += d; });
    stream.stderr.on('data', (d) => { errOut += d; });
    stream.on('close', (code) => {
      if (out.trim()) console.log(out.trim());
      if (errOut.trim()) console.error(errOut.trim());

      if (code !== 0) {
        c.exec(`rm -f -- '${remoteTmp}'`, () => {
          c.end();
          process.exitCode = typeof code === 'number' ? code : 1;
        });
        return;
      }

      c.sftp((sftpErr, sftp) => {
        if (sftpErr) {
          console.error('[ERROR] sftp failed:', sftpErr.message);
          c.exec(`rm -f -- '${remoteTmp}'`, () => {
            c.end();
            process.exitCode = 1;
          });
          return;
        }
        sftp.fastGet(remoteTmp, OUT, (getErr) => {
          c.exec(`rm -f -- '${remoteTmp}'`, () => {
            if (getErr) {
              console.error('[ERROR] download failed:', getErr.message);
              c.end();
              process.exitCode = 1;
              return;
            }
            console.log('saved:', OUT, fs.statSync(OUT).size, 'bytes');
            c.end();
          });
        });
      });
    });
  });
});

c.on('error', (err) => {
  console.error('[ERROR] ssh failed:', err.message);
  process.exit(1);
});

c.connect({ host: HOST, port: PORT, username: USER, privateKey: KEY, readyTimeout: 20000 });
