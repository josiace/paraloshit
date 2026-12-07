import * as vscode from 'vscode';
import { readConfig } from './config';
import { Translator, translateWithLibreTranslate, translateWithMyMemory } from './translator';

const CODE_SEGMENT = /(```[\s\S]*?```|`[^`\n]*`)/g;

export function registerHoverTranslator(context: vscode.ExtensionContext): vscode.Disposable {
    let registration: vscode.Disposable | undefined;
    let statusItem: vscode.StatusBarItem | undefined;

    const register = () => {
        if (registration) {
            registration.dispose();
            registration = undefined;
        }
        if (statusItem) {
            statusItem.dispose();
            statusItem = undefined;
        }

        const cfg = readConfig();
        if (!cfg.enabled || cfg.languages.length === 0) {
            return;
        }

        statusItem = vscode.window.createStatusBarItem(vscode.StatusBarAlignment.Right, 50);
        statusItem.name = 'Code Doc Translator';
        statusItem.text = `$(globe) ${cfg.targetLanguage}`;
        statusItem.tooltip = `Traduction des infobulles vers « ${cfg.targetLanguage} » (cliquez pour activer/désactiver)`;
        statusItem.command = 'codeDocTranslator.toggle';
        statusItem.show();

        const translator = new Translator(
            cfg.provider === 'libretranslate' ? translateWithLibreTranslate : translateWithMyMemory
        );

        registration = vscode.languages.registerHoverProvider(cfg.languages, {
            async provideHover(document, position, _token) {
                const cfgNow = readConfig();
                if (!cfgNow.enabled) {
                    return undefined;
                }
                return translateHover(document, position, translator, cfgNow.targetLanguage, cfgNow.apiKey, cfgNow.libreTranslateUrl);
            }
        });
    };

    register();

    const toggleCommand = vscode.commands.registerCommand('codeDocTranslator.toggle', async () => {
        const cfg = vscode.workspace.getConfiguration('codeDocTranslator');
        const current = cfg.get<boolean>('enabled', true);
        await cfg.update('enabled', !current, vscode.ConfigurationTarget.Global);
    });

    const configListener = vscode.workspace.onDidChangeConfiguration((event) => {
        if (event.affectsConfiguration('codeDocTranslator')) {
            register();
        }
    });

    context.subscriptions.push({ dispose: () => registration?.dispose() }, toggleCommand, configListener);
    return vscode.Disposable.from(toggleCommand, configListener, { dispose: () => registration?.dispose() });
}

async function translateHover(
    document: vscode.TextDocument,
    position: vscode.Position,
    translator: Translator,
    target: string,
    apiKey: string,
    libreTranslateUrl: string
): Promise<vscode.Hover | undefined> {
    const hovers = await vscode.commands.executeCommand<vscode.Hover[]>(
        'vscode.executeHoverProvider',
        document.uri,
        position
    );

    const parts: vscode.MarkdownString[] = [];
    let found = false;

    for (const hover of hovers) {
        for (const content of hover.contents) {
            if (content instanceof vscode.MarkdownString) {
                found = true;
                const translated = await translateMarkdown(content.value, translator, target, apiKey, libreTranslateUrl);
                const md = new vscode.MarkdownString(translated);
                md.isTrusted = content.isTrusted;
                md.supportThemeIcons = content.supportThemeIcons;
                parts.push(md);
            } else if (typeof content === 'string') {
                found = true;
                const translated = await translateMarkdown(content, translator, target, apiKey, libreTranslateUrl);
                parts.push(new vscode.MarkdownString(translated));
            } else if (content && typeof content === 'object' && 'value' in content && 'language' in content) {
                parts.push(new vscode.MarkdownString(`\`\`\`${content.language}\n${content.value}\n\`\`\``));
            }
        }
    }

    if (!found || parts.length === 0) {
        return undefined;
    }

    parts.unshift(new vscode.MarkdownString(`🌐 **Traduction (${target})**`));
    return new vscode.Hover(parts);
}

async function translateMarkdown(
    value: string,
    translator: Translator,
    target: string,
    apiKey: string,
    libreTranslateUrl: string
): Promise<string> {
    const segments = value.split(CODE_SEGMENT);
    const result: string[] = [];

    for (const segment of segments) {
        if (segment === undefined) {
            continue;
        }
        if (segment.startsWith('```') || (segment.startsWith('`') && segment.endsWith('`'))) {
            result.push(segment);
            continue;
        }
        if (!/\p{L}/u.test(segment)) {
            result.push(segment);
            continue;
        }
        try {
            result.push(await translator.translate(segment, target, apiKey, libreTranslateUrl));
        } catch {
            result.push(segment);
        }
    }

    return result.join('');
}
