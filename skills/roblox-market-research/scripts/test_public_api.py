from public_api import build_url, NoRedirect

def main():
    assert build_url('sorts') == 'https://apis.roblox.com/explore-api/v1/get-sorts'
    assert build_url('games', query='universeIds=1%2C2').endswith('?universeIds=1%2C2')
    assert build_url('passes', '1').endswith('/universes/1/game-passes')
    for endpoint, universe, query in [('passes', '0', ''), ('products', '../x', ''),
                                     ('games', None, 'token=secret')]:
        try: build_url(endpoint, universe, query)
        except ValueError: pass
        else: raise AssertionError('invalid request accepted')
    try: NoRedirect().redirect_request()
    except RuntimeError: pass
    else: raise AssertionError('redirect accepted')
    print('PASS: public endpoint construction, identifiers, credential/redirect refusal; no network')

if __name__ == '__main__': main()
