const MAX_CHUNK_LENGTH = 450;
const MAX_CACHE_ENTRIES = 500;
const REQUEST_TIMEOUT_MS = 8000;

interface TranslationRequest {
    text: string;
    target: string;
    libreTranslateUrl?: string;
    apiKey?: string;
}

export type TranslationProvider = (request: TranslationRequest) => Promise<string>;

export class Translator {
    private readonly cache = new Map<string, string>();
    private readonly inFlight = new Map<string, Promise<string>>();

    constructor(private readonly provider: TranslationProvider) {}

    async translate(text: string, target: string, apiKey?: string, libreTranslateUrl?: string): Promise<string> {
        const trimmed = text.trim();
        if (!trimmed || !/\p{L}/u.test(trimmed)) {
            return text;
        }

        const chunks = splitIntoChunks(trimmed, MAX_CHUNK_LENGTH);
        const translated: string[] = [];
        for (const chunk of chunks) {
            translated.push(await this.translateChunk(chunk, target, apiKey, libreTranslateUrl));
        }

        const leading = text.match(/^\s*/)?.[0] ?? '';
        const trailing = text.match(/\s*$/)?.[0] ?? '';
        return leading + translated.join(' ') + trailing;
    }

    private async translateChunk(chunk: string, target: string, apiKey?: string, libreTranslateUrl?: string): Promise<string> {
        const key = `${target}::${chunk}`;
        const cached = this.cache.get(key);
        if (cached !== undefined) {
            this.cache.delete(key);
            this.cache.set(key, cached);
            return cached;
        }

        const pending = this.inFlight.get(key);
        if (pending) {
            return pending;
        }

        const promise = this.provider({ text: chunk, target, apiKey, libreTranslateUrl })
            .then((result) => {
                this.cache.set(key, result);
                if (this.cache.size > MAX_CACHE_ENTRIES) {
                    const oldest = this.cache.keys().next().value;
                    if (oldest !== undefined) {
                        this.cache.delete(oldest);
                    }
                }
                return result;
            })
            .finally(() => {
                this.inFlight.delete(key);
            });

        this.inFlight.set(key, promise);
        return promise;
    }
}

export async function translateWithMyMemory(request: TranslationRequest): Promise<string> {
    const url = 'https://api.mymemory.translated.net/get'
        + `?q=${encodeURIComponent(request.text)}&langpair=en|${encodeURIComponent(request.target)}`;

    const response = await fetchWithTimeout(url);
    if (!response.ok) {
        throw new Error(`MyMemory HTTP ${response.status}`);
    }
    const data = (await response.json()) as { responseData?: { translatedText?: string }; responseStatus?: number | string };
    const translated = data.responseData?.translatedText;
    if (typeof translated !== 'string' || translated.length === 0) {
        throw new Error('MyMemory: réponse invalide');
    }
    return decoded(translated);
}

export async function translateWithLibreTranslate(request: TranslationRequest): Promise<string> {
    const base = (request.libreTranslateUrl || 'https://libretranslate.com').replace(/\/+$/, '');
    const response = await fetchWithTimeout(`${base}/translate`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
            q: request.text,
            source: 'en',
            target: request.target,
            format: 'text',
            api_key: request.apiKey || undefined
        })
    });

    if (!response.ok) {
        throw new Error(`LibreTranslate HTTP ${response.status}`);
    }
    const data = (await response.json()) as { translatedText?: string };
    const translated = data.translatedText;
    if (typeof translated !== 'string' || translated.length === 0) {
        throw new Error('LibreTranslate: réponse invalide');
    }
    return translated;
}

async function fetchWithTimeout(url: string, init?: RequestInit): Promise<Response> {
    const controller = new AbortController();
    const timer = setTimeout(() => controller.abort(), REQUEST_TIMEOUT_MS);
    try {
        return await fetch(url, { ...init, signal: controller.signal });
    } finally {
        clearTimeout(timer);
    }
}

function decoded(text: string): string {
    return text
        .replace(/&quot;/g, '"')
        .replace(/&#39;/g, "'")
        .replace(/&amp;/g, '&')
        .replace(/&lt;/g, '<')
        .replace(/&gt;/g, '>');
}

export function splitIntoChunks(text: string, maxLength: number): string[] {
    if (text.length <= maxLength) {
        return [text];
    }

    const sentences = text.split(/(?<=[.!?。])\s+/);
    const chunks: string[] = [];
    let current = '';

    for (const sentence of sentences) {
        if (sentence.length > maxLength) {
            if (current) {
                chunks.push(current.trim());
                current = '';
            }
            for (const piece of splitHard(sentence, maxLength)) {
                chunks.push(piece.trim());
            }
            continue;
        }
        if ((current + ' ' + sentence).trim().length > maxLength) {
            chunks.push(current.trim());
            current = sentence;
        } else {
            current = current ? `${current} ${sentence}` : sentence;
        }
    }
    if (current.trim()) {
        chunks.push(current.trim());
    }
    return chunks;
}

function splitHard(text: string, maxLength: number): string[] {
    const parts: string[] = [];
    for (let i = 0; i < text.length; i += maxLength) {
        parts.push(text.slice(i, i + maxLength));
    }
    return parts;
}
