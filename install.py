"""Install the signed HAP over this board's USB HDC connection."""
import base64
import hashlib
from pathlib import Path
import subprocess
import uuid


def hdc(*args):
    result = subprocess.run(['hdc', *map(str, args)], capture_output=True, text=True,
                            encoding='utf-8', errors='replace', timeout=60)
    output = (result.stdout + result.stderr).strip()
    if result.returncode or '[Fail]' in output:
        raise RuntimeError(output)
    return output


def install():
    data = Path(__file__).with_name('FeedBench.hap').read_bytes()
    digest = hashlib.sha256(data).hexdigest()
    target = '/data/local/tmp/feedbench-' + uuid.uuid4().hex[:10] + '.hap'
    print('Uploading', target, flush=True)
    # Large hdc file sends stall USB on this board. Stay below the Windows command limit.
    chunk = 18 * 1024
    for offset in range(0, len(data), chunk):
        part = base64.b64encode(data[offset:offset + chunk]).decode()
        result = hdc('shell', f'echo {part} | base64 -d >> {target}')
        if result:
            raise RuntimeError(result)
    actual = hdc('shell', f'openssl dgst -sha256 {target}')
    if not actual.endswith(digest):
        raise RuntimeError(f'SHA-256 mismatch: {actual}')
    print(digest, flush=True)
    result = hdc('shell', f'bm install -r -p {target}')
    print(result)
    hdc('shell', f'rm -f {target}')
    if 'success' not in result.lower():
        raise RuntimeError(result)


if __name__ == '__main__':
    install()
