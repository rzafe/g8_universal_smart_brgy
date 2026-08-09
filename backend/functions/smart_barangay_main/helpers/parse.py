import base64
from io import BytesIO

from requests_toolbelt.multipart import decoder


def _header_value(headers, name):
    name = name.lower()
    for k, v in (headers or {}).items():
        if k.lower() == name:
            return v
    return None


def parse_event(event):
    """Parse an API Gateway multipart/form-data event into (data, files)."""
    headers = event.get("headers") or {}
    content_type = _header_value(headers, "content-type") or ""
    body = event.get("body") or ""
    if event.get("isBase64Encoded"):
        body = base64.b64decode(body)
    elif isinstance(body, str):
        body = body.encode()

    data, files = {}, []
    multipart = decoder.MultipartDecoder(body, content_type)
    for part in multipart.parts:
        disposition = part.headers.get(b"Content-Disposition", b"").decode()
        params = {}
        for piece in disposition.split(";"):
            piece = piece.strip()
            if "=" in piece:
                k, v = piece.split("=", 1)
                params[k.strip()] = v.strip().strip('"')
        field_name = params.get("name")
        if not field_name:
            continue
        if "filename" in params and params["filename"]:
            files.append({
                "field_name": field_name,
                "filename": params["filename"],
                "content": BytesIO(part.content),
            })
        else:
            data[field_name] = part.text
    return data, files
