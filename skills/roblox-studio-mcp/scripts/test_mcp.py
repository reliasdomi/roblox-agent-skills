import json
import sys
from pathlib import Path
from studiomcp import MCP
from drive import Driver

def main():
    with MCP([sys.executable, str(Path(__file__).with_name('test_stdio_server.py'))]) as m:
        assert m.tools()[0]['name'] == 'get_studio_state'
        assert 'content' in m.call('list_roblox_studios', {})
        try:
            m.call('get_studio_state', {})
        except ValueError:
            pass
        else:
            raise AssertionError('missing target accepted')
        d = Driver(m, 'fixture-studio')
        result = d.console('Client')
        assert json.loads(result['content'][0]['text'])['studio_id'] == 'fixture-studio'
        try:
            d.click(1, 2, read_state=lambda: False, predicate=bool, timeout=0.01)
        except TimeoutError:
            pass
        else:
            raise AssertionError('transport success must not pass a failed click')
        assert d.click(1, 2, read_state=lambda: True, predicate=bool)
        try:
            d.call('bad', {})
        except RuntimeError:
            pass
        else:
            raise AssertionError('tool error ignored')
    print('PASS: local stdio protocol, explicit target, tool errors, click postcondition')

if __name__ == '__main__': main()
