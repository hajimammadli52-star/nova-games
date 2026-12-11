const chunkSize = 180000;
const maxChunks = 32;

export class SaveConflict extends Error {}

async function transform(data, stream) {
    return new Uint8Array(await new Response(new Blob([data]).stream().pipeThrough(stream)).arrayBuffer());
}

export async function pack(raw) {
    const data = await transform(new TextEncoder().encode(raw), new CompressionStream('gzip'));
    const parts = [];
    for (let offset = 0; offset < data.length; offset += chunkSize) {
        const segment = data.subarray(offset, offset + chunkSize);
        if (parts.length === maxChunks) throw new RangeError('Cloud save exceeds storage capacity');
        parts.push(btoa(Array.from(segment, byte => String.fromCharCode(byte)).join('')));
    }
    return parts;
}

export async function unpack(parts) {
    if (!parts.length || parts.length > maxChunks || parts.some(part => typeof part !== 'string' || part.length > 240000)) {
        throw new Error('Invalid cloud save parts');
    }
    const bytes = new Blob(parts.map(part => Uint8Array.from(atob(part), letter => letter.charCodeAt(0))));
    const stream = bytes.stream().pipeThrough(new DecompressionStream('gzip'));
    return new Response(stream).text();
}

export function chooseSave({ local, remote, marker, localHash }) {
    if (!local) return remote ? 'remote' : 'empty';
    if (!remote) return 'local';
    if (localHash === remote.hash) return 'same';
    if (marker?.hash === localHash) return 'remote';
    if (marker?.revision === remote.revision) return 'local';
    return 'conflict';
}

export function createCloudStore(api, db) {
    const manifest = uid => api.doc(db, 'players', uid, 'campaign', 'current');
    const part = (uid, index) => api.doc(db, 'players', uid, 'campaignParts', String(index));
    return {
        async read(uid) {
            const snapshot = await api.runTransaction(db, async transaction => {
                const header = (await transaction.get(manifest(uid))).data();
                if (!header) return null;
                if (!Number.isInteger(header.parts) || header.parts < 1 || header.parts > maxChunks) {
                    throw new Error('Invalid cloud save manifest');
                }
                const parts = await Promise.all(Array.from({ length: header.parts }, (_, index) =>
                    transaction.get(part(uid, index)).then(result => result.data()?.data)));
                return { revision: header.revision, hash: header.hash, parts };
            });
            if (!snapshot) return null;
            return { revision: snapshot.revision, hash: snapshot.hash, raw: await unpack(snapshot.parts) };
        },

        async write(uid, expectedRevision, hash, raw) {
            const parts = await pack(raw);
            return api.runTransaction(db, async transaction => {
                const header = (await transaction.get(manifest(uid))).data();
                const revision = header?.revision ?? 0;
                if (header?.hash === hash) return revision;
                if (revision !== expectedRevision) throw new SaveConflict('Cloud save changed on another device');
                for (const [index, data] of parts.entries()) transaction.set(part(uid, index), { data });
                for (let index = parts.length; index < (header?.parts ?? 0); index++) transaction.delete(part(uid, index));
                transaction.set(manifest(uid), { revision: revision + 1, parts: parts.length, hash });
                return revision + 1;
            });
        },
    };
}
