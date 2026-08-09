import os
import uuid
from pathlib import Path


def generate_key(prefix, user_id, filename):
    name, _, ext = filename.rpartition(".")
    name = name or "file"
    unique = uuid.uuid4().hex[:8]
    suffix = f".{ext}" if ext else ""
    return f"{prefix}/{user_id}/{name}_{unique}{suffix}"


def _upload_one(content, key, content_type):
    """Upload to S3 when configured; otherwise write to LOCAL_UPLOADS_DIR."""
    content.seek(0)
    body = content.read()
    bucket = os.environ.get("S3_BUCKET_NAME")
    local_dir = os.environ.get("LOCAL_UPLOADS_DIR")
    if bucket and not local_dir:
        import boto3
        boto3.client("s3").put_object(Bucket=bucket, Key=key, Body=body, ContentType=content_type)
        return f"https://{bucket}.s3.amazonaws.com/{key}"
    # local fallback
    base = local_dir or os.path.join(os.getcwd(), "uploads_local")
    path = os.path.join(base, key.replace("/", os.sep))
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "wb") as fh:
        fh.write(body)
    # RFC 8089 file URI, correct on both Windows (file:///C:/...) and POSIX (file:///...).
    return Path(os.path.abspath(path)).as_uri()


def upload_files_from_list(files, prefix, user_id):
    urls = {}
    for f in files:
        key = generate_key(prefix, user_id, f.get("filename") or "file")
        ctype = "image/jpeg" if key.endswith((".jpg", ".jpeg")) else "application/octet-stream"
        urls[f["field_name"]] = _upload_one(f["content"], key, ctype)
    return urls


def presigned_get_url(key, expires=300):
    """Return a time-limited GET URL for a private S3 object.

    When S3 is not configured (local dev), returns a file:// URI to the local
    fallback path so callers behave the same.
    """
    bucket = os.environ.get("S3_BUCKET_NAME")
    local_dir = os.environ.get("LOCAL_UPLOADS_DIR")
    if bucket and not local_dir:
        import boto3
        return boto3.client("s3").generate_presigned_url(
            "get_object",
            Params={"Bucket": bucket, "Key": key},
            ExpiresIn=expires,
        )
    base = local_dir or os.path.join(os.getcwd(), "uploads_local")
    path = os.path.join(base, key.replace("/", os.sep))
    return Path(os.path.abspath(path)).as_uri()


def key_from_url(url):
    """Extract the S3 object key from a stored URL (or pass through a raw key)."""
    marker = ".amazonaws.com/"
    idx = url.find(marker)
    return url[idx + len(marker):] if idx != -1 else url
