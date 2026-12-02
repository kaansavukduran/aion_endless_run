"""Reassemble bounded passive Android records; never accept a partial JSON packet."""
import base64,json

def decode_packets(text, prefix):
    complete = []
    pending = {}
    for line in text.splitlines():
        if 'AION_CHUNK ' in line:
            kind, sequence, index, count, part = line.split('AION_CHUNK ', 1)[1].split(' ', 4)
            if kind + ' ' != prefix:
                continue
            index, count = int(index), int(count)
            if not 0 <= index < count <= 1000:
                raise ValueError('Invalid Android chunk indices')
            key = (kind, sequence, count)
            # Recreating a view can restart its sequence. Only a new first
            # chunk can start a record and completed records are immutable.
            if index == 0:
                pending[key] = []
            parts = pending.get(key)
            if parts is None or index != len(parts):
                pending.pop(key, None)
                continue
            parts.append(part.strip())
            if len(parts) == count:
                raw = base64.b64decode(''.join(pending.pop(key)), validate=True)
                complete.append(json.loads(raw.decode('utf-8')))
        elif prefix in line:
            complete.append(json.loads(line.split(prefix, 1)[1]))
    return complete
