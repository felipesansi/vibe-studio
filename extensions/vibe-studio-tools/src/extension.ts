import * as vscode from "vscode";
import { execFile } from "node:child_process";
import { promisify } from "node:util";
import * as path from "node:path";
import { access } from "node:fs/promises";

const execFileAsync = promisify(execFile);

type DotnetTemplate = {
  label: string;
  description: string;
  template: string;
};

const templates: DotnetTemplate[] = [
  { label: "Aplicativo de Console", description: "Aplicação .NET para terminal", template: "console" },
  { label: "ASP.NET Core Web API", description: "API HTTP com ASP.NET Core", template: "webapi" },
  { label: "ASP.NET Core MVC", description: "Aplicação web com controllers e views", template: "mvc" },
  { label: "Biblioteca de Classes", description: "Biblioteca reutilizável .NET", template: "classlib" }
];

async function runDotnet(args: string[], cwd?: string): Promise<string> {
  const { stdout, stderr } = await execFileAsync("dotnet", args, {
    cwd,
    windowsHide: true,
    maxBuffer: 4 * 1024 * 1024
  });
  return [stdout, stderr].filter(Boolean).join("\n").trim();
}

async function checkDotnet(): Promise<void> {
  try {
    const output = await runDotnet(["--list-sdks"]);
    if (!output) {
      void vscode.window.showWarningMessage("Nenhum SDK .NET foi encontrado. Instale o SDK .NET e tente novamente.");
      return;
    }
    const sdks = output.split(/\r?\n/).filter(Boolean);
    const preferred = sdks.filter(line => /^10\.|^11\./.test(line));
    const message = preferred.length
      ? `SDKs .NET encontrados: ${preferred.join(", ")}`
      : `SDKs instalados: ${sdks.join(", ")}. O Vibe Studio recomenda .NET 10 ou superior.`;
    void vscode.window.showInformationMessage(message);
  } catch (error) {
    const detail = error instanceof Error ? error.message : String(error);
    void vscode.window.showErrorMessage(`Não foi possível executar dotnet: ${detail}`);
  }
}

async function createDotnetProject(): Promise<void> {
  const selected = await vscode.window.showQuickPick(
    templates.map(item => ({ label: item.label, description: item.description, template: item.template })),
    { title: "Vibe Studio — Novo projeto .NET", placeHolder: "Selecione o tipo de projeto" }
  );
  if (!selected) return;

  const name = await vscode.window.showInputBox({
    title: "Nome do projeto",
    value: "MeuProjeto",
    validateInput: value => /^[A-Za-z_][A-Za-z0-9_]*$/.test(value)
      ? undefined
      : "Use apenas letras, números e sublinhado; comece com letra ou sublinhado."
  });
  if (!name) return;

  const folders = await vscode.window.showOpenDialog({
    title: "Selecione a pasta onde o projeto será criado",
    canSelectFiles: false,
    canSelectFolders: true,
    canSelectMany: false,
    openLabel: "Criar nesta pasta"
  });
  if (!folders?.[0]) return;

  const outputDir = path.join(folders[0].fsPath, name);
  try {
    await access(outputDir);
    void vscode.window.showWarningMessage(`A pasta ${outputDir} já existe. Escolha outro nome ou local para evitar sobrescrever arquivos.`);
    return;
  } catch (error) {
    if ((error as NodeJS.ErrnoException).code !== "ENOENT") {
      const detail = error instanceof Error ? error.message : String(error);
      void vscode.window.showErrorMessage(`Não foi possível verificar a pasta de destino: ${detail}`);
      return;
    }
  }

  const create = await vscode.window.showWarningMessage(
    `O projeto será criado em ${outputDir}. Deseja continuar?`,
    { modal: true },
    "Criar projeto"
  );
  if (create !== "Criar projeto") return;

  await vscode.window.withProgress({
    location: vscode.ProgressLocation.Notification,
    title: `Criando projeto .NET ${name}...`,
    cancellable: false
  }, async () => {
    try {
      await runDotnet(["new", selected.template, "--name", name, "--output", outputDir], folders[0].fsPath);
      const document = await vscode.workspace.openTextDocument({
        language: "plaintext",
        content: `Projeto ${name} criado com sucesso.\nTemplate: ${selected.template}\nPasta: ${outputDir}\n`
      });
      await vscode.window.showTextDocument(document, { preview: true });
      const open = await vscode.window.showInformationMessage("Projeto .NET criado com sucesso.", "Abrir projeto");
      if (open === "Abrir projeto") {
        await vscode.commands.executeCommand("vscode.openFolder", vscode.Uri.file(outputDir), false);
      }
    } catch (error) {
      const detail = error instanceof Error ? error.message : String(error);
      void vscode.window.showErrorMessage(`Falha ao criar projeto .NET: ${detail}`);
    }
  });
}

export function activate(context: vscode.ExtensionContext): void {
  context.subscriptions.push(
    vscode.commands.registerCommand("vibeStudio.createDotnetProject", createDotnetProject),
    vscode.commands.registerCommand("vibeStudio.checkDotnet", checkDotnet)
  );
}

export function deactivate(): void {
  // Nenhum recurso persistente precisa ser encerrado.
}
