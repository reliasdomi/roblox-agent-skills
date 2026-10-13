"""Scenario primitives; caller supplies state readers and explicit Studio target."""
import base64
import time
from pathlib import Path

class Driver:
    def __init__(self, transport, studio_id):
        if not studio_id:
            raise ValueError('select a studio explicitly')
        self.transport, self.studio_id = transport, studio_id

    def call(self, tool, arguments, timeout=30):
        args = dict(arguments, studio_id=self.studio_id)
        return self.transport.call(tool, args, timeout=timeout)

    def lua(self, context, code):
        return self.call('execute_luau', {'datamodel_type': context, 'code': code})

    def wait_state(self, read_state, predicate, timeout=30, poll=0.25):
        deadline = time.monotonic() + timeout
        while time.monotonic() < deadline:
            state = read_state()
            if state is not None and predicate(state):
                return state
            time.sleep(min(poll, max(0, deadline - time.monotonic())))
        raise TimeoutError('scenario postcondition was not observed')

    def play(self, start):
        return self.call('start_stop_play', {'is_start': bool(start)})

    def click(self, x, y, *, read_state, predicate, timeout=5):
        self.call('user_mouse_input', {'datamodel_type': 'Client', 'actions': [
            {'action': 'moveTo', 'x': int(x), 'y': int(y)},
            {'action': 'mouseButtonClick', 'mouse_button': 'left'},
            {'action': 'wait', 'wait_time_ms': 350},
        ]})
        return self.wait_state(read_state, predicate, timeout=timeout)

    def screenshot(self, path):
        result = self.call('screen_capture', {'capture_id': Path(path).stem})
        for part in result.get('content', []):
            if part.get('type') == 'image':
                Path(path).write_bytes(base64.b64decode(part['data'], validate=True))
                return Path(path)
        raise RuntimeError('no image in capture result')

    def console(self, context):
        return self.call('get_console_output', {'datamodel_type': context})
