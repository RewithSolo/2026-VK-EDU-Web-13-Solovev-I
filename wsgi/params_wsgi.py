"""
Simple WSGI script that displays GET and POST parameters.
Runs on localhost:8081
"""

def application(environ, start_response):
    """WSGI application to display query parameters."""

    # Get method
    method = environ.get('REQUEST_METHOD', 'GET')

    # Parse query string for GET parameters
    from urllib.parse import parse_qs
    query_string = environ.get('QUERY_STRING', '')
    get_params = parse_qs(query_string) if query_string else {}

    # Parse POST data
    post_params = {}
    if method == 'POST':
        try:
            content_length = int(environ.get('CONTENT_LENGTH', 0))
            if content_length > 0:
                request_body = environ['wsgi.input'].read(content_length)
                post_params = parse_qs(request_body.decode('utf-8'))
        except (ValueError, KeyError):
            pass

    # Build response
    get_content = format_params(get_params) or '<span class="empty">No GET parameters</span>'
    post_content = format_params(post_params) or '<span class="empty">No POST parameters</span>'

    html_parts = [
        '<!DOCTYPE html>',
        '<html>',
        '<head>',
        '    <title>Parameters Display</title>',
        '    <meta charset="utf-8">',
        '    <style>',
        '        body { font-family: Arial; margin: 20px; }',
        '        h1 { color: #333; }',
        '        .params { background: #f5f5f5; padding: 15px; border-radius: 5px; }',
        '        .empty { color: #999; }',
        '    </style>',
        '</head>',
        '<body>',
        '    <h1>Request Parameters</h1>',
        '    <p><strong>Method:</strong> ' + method + '</p>',
        '    <h2>GET Parameters</h2>',
        '    <div class="params">',
        '        ' + get_content,
        '    </div>',
        '    <h2>POST Parameters</h2>',
        '    <div class="params">',
        '        ' + post_content,
        '    </div>',
        '    <hr>',
        '    <p><small>Sample: http://localhost:9001/?name=John&age=30</small></p>',
        '</body>',
        '</html>'
    ]

    html = '\n'.join(html_parts)

    response_headers = [('Content-Type', 'text/html; charset=utf-8')]
    start_response('200 OK', response_headers)
    return [html.encode('utf-8')]


def format_params(params_dict):
    """Format parameters dictionary for display."""
    if not params_dict:
        return ''

    html = '<table border="1" cellpadding="10"><tr><th>Name</th><th>Value</th></tr>'
    for key, values in params_dict.items():
        for value in values:
            html += '<tr><td>' + html_escape(key) + '</td><td>' + html_escape(value) + '</td></tr>'
    html += '</table>'
    return html


def html_escape(text):
    """Escape HTML special characters."""
    return (text
            .replace('&', '&amp;')
            .replace('<', '&lt;')
            .replace('>', '&gt;')
            .replace('"', '&quot;')
            .replace("'", '&#39;'))
