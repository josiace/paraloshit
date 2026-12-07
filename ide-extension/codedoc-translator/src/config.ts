import * as vscode from 'vscode';

export interface TranslateConfig {
    enabled: boolean;
    targetLanguage: string;
    provider: 'mymemory' | 'libretranslate';
    libreTranslateUrl: string;
    apiKey: string;
    languages: string[];
}

export function readConfig(): TranslateConfig {
    const cfg = vscode.workspace.getConfiguration('codeDocTranslator');
    return {
        enabled: cfg.get<boolean>('enabled', true),
        targetLanguage: cfg.get<string>('targetLanguage', 'fr'),
        provider: cfg.get<'mymemory' | 'libretranslate'>('provider', 'mymemory'),
        libreTranslateUrl: cfg.get<string>('libreTranslateUrl', 'https://libretranslate.com'),
        apiKey: cfg.get<string>('apiKey', ''),
        languages: cfg.get<string[]>('languages', [])
    };
}
