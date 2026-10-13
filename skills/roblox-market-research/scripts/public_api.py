#!/usr/bin/env python3
"""Read one Roblox public endpoint; no authentication or alternate host support."""
import argparse
import json
import re
import urllib.parse
import urllib.request

ENDPOINTS = {
    'sorts': 'https://apis.roblox.com/explore-api/v1/get-sorts',
    'chart': 'https://apis.roblox.com/explore-api/v1/get-sort-content',
    'games': 'https://games.roblox.com/v1/games',
    'votes': 'https://games.roblox.com/v1/games/votes',
    'passes': 'https://apis.roblox.com/game-passes/v1/universes/{universe}/game-passes',
    'products': 'https://apis.roblox.com/developer-products/v2/universes/{universe}/developerproducts',
    'search': 'https://apis.roblox.com/search-api/omni-search',
}

class NoRedirect(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, *args, **kwargs):
        raise RuntimeError('public API redirect refused; review endpoint manually')

def build_url(endpoint, universe=None, query=''):
    url = ENDPOINTS[endpoint]
    if '{universe}' in url:
        if not universe or not re.fullmatch(r'[1-9][0-9]*', str(universe)):
            raise ValueError('positive universe identifier required for catalog requests')
        url = url.format(universe=universe)
    parameters = urllib.parse.parse_qsl(query, keep_blank_values=True, strict_parsing=True)
    if any(key.lower() in ('key', 'api_key', 'apikey', 'token', 'authorization') for key, _ in parameters):
        raise ValueError('public requests must not contain credentials')
    return url + ('?' + urllib.parse.urlencode(parameters) if parameters else '')

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('endpoint', choices=ENDPOINTS)
    parser.add_argument('--universe')
    parser.add_argument('--query', default='', help='parameters from an inspected request/schema')
    args = parser.parse_args()
    url = build_url(args.endpoint, args.universe, args.query)
    with urllib.request.build_opener(NoRedirect()).open(url, timeout=30) as response:
        payload = json.load(response)
    print(json.dumps(payload, indent=2))

if __name__ == '__main__': main()
