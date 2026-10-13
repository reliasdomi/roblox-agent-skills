#!/usr/bin/env python3
"""Sequential, bounded JSON-RPC MCP client over a local process's stdio."""
import argparse
import json
import queue
import subprocess
import threading
import time

class MCP:
    def __init__(self, command):
        self.proc = subprocess.Popen(command, stdin=subprocess.PIPE, stdout=subprocess.PIPE,
                                     stderr=subprocess.DEVNULL, text=True)
        self.messages = queue.Queue()
        self.serial = 0
        threading.Thread(target=self._reader, daemon=True).start()
        try:
            self.request('initialize', {'protocolVersion': '2024-11-05', 'capabilities': {},
                         'clientInfo': {'name': 'example-studio-client', 'version': '1.0'}}, 30)
            self.send({'jsonrpc': '2.0', 'method': 'notifications/initialized', 'params': {}})
        except Exception:
            self.close()
            raise

    def _reader(self):
        for line in self.proc.stdout:
            try:
                self.messages.put(json.loads(line))
            except ValueError:
                continue
        self.messages.put(None)

    def send(self, message):
        self.proc.stdin.write(json.dumps(message) + '\n')
        self.proc.stdin.flush()

    def request(self, method, params, timeout=30):
        self.serial += 1
        identifier = self.serial
        self.send({'jsonrpc': '2.0', 'id': identifier, 'method': method, 'params': params})
        deadline = time.monotonic() + timeout
        while True:
            remaining = deadline - time.monotonic()
            if remaining <= 0:
                raise TimeoutError('MCP request deadline')
            try:
                message = self.messages.get(timeout=remaining)
            except queue.Empty as exc:
                raise TimeoutError('MCP request deadline') from exc
            if message is None:
                raise RuntimeError('MCP process closed stdout')
            if 'method' in message and 'id' in message:
                self.send({'jsonrpc': '2.0', 'id': message['id'],
                           'error': {'code': -32601, 'message': 'client method unsupported'}})
            if message.get('id') == identifier and 'method' not in message:
                if 'error' in message:
                    raise RuntimeError('MCP JSON-RPC error: ' + json.dumps(message['error']))
                return message.get('result', {})

    def tools(self):
        result, cursor = [], None
        while True:
            page = self.request('tools/list', {'cursor': cursor} if cursor else {})
            result.extend(page.get('tools', []))
            cursor = page.get('nextCursor')
            if not cursor:
                return result

    def call(self, name, arguments, timeout=30):
        if name != 'list_roblox_studios' and not arguments.get('studio_id'):
            raise ValueError('explicit studio_id required')
        result = self.request('tools/call', {'name': name, 'arguments': arguments}, timeout)
        if result.get('isError'):
            raise RuntimeError('MCP tool reported an error')
        return result

    def close(self):
        if self.proc.poll() is None:
            self.proc.terminate()
            try:
                self.proc.wait(timeout=2)
            except subprocess.TimeoutExpired:
                self.proc.kill()
                self.proc.wait()
        self.proc.stdin.close()
        self.proc.stdout.close()

    def __enter__(self): return self
    def __exit__(self, *_): self.close()

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--tool')
    parser.add_argument('--arguments', default='{}')
    parser.add_argument('command', nargs=argparse.REMAINDER,
                        help='-- followed by local MCP executable and arguments')
    args = parser.parse_args()
    command = args.command[1:] if args.command[:1] == ['--'] else args.command
    if not command:
        parser.error('supply the local MCP executable; no network transport is supported')
    with MCP(command) as client:
        result = client.call(args.tool, json.loads(args.arguments)) if args.tool else client.tools()
        print(json.dumps(result, indent=2))

if __name__ == '__main__': main()
