"""Local test double only; never connects to Studio."""
import json
import sys
for line in sys.stdin:
    request = json.loads(line)
    if 'id' not in request:
        continue
    if request['method'] == 'tools/list':
        result = {'tools': [{'name': 'get_studio_state', 'inputSchema': {}}]}
    elif request['method'] == 'tools/call':
        args = request['params']['arguments']
        result = {'isError': request['params']['name'] == 'bad', 'content': [
            {'type': 'text', 'text': json.dumps(args)}]}
    else:
        result = {'protocolVersion': '2024-11-05', 'capabilities': {},
                  'serverInfo': {'name': 'local-double', 'version': '1'}}
    print(json.dumps({'jsonrpc': '2.0', 'id': request['id'], 'result': result}), flush=True)
