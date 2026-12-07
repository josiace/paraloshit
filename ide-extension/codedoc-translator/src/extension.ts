import * as vscode from 'vscode';
import { registerHoverTranslator } from './hover';

export function activate(context: vscode.ExtensionContext): void {
    context.subscriptions.push(registerHoverTranslator(context));
}

export function deactivate(): void {}
