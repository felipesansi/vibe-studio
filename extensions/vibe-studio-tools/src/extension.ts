import * as vscode from "vscode";
import { execFile } from "node:child_process";
import { promisify } from "node:util";
import * as path from "node:path";
import { access } from "node:fs/promises";

const execFileAsync = promisify(execFile);
const output = vscode.window.createOutputChannel("Vibe Studio");

type DotnetTemplate = {
  label: string;
  description: string;
  template: string;
};

type GitHubRepository = {
  full_name: string;
  name: string;
  description: string | null;
  private: boolean;
  clone_url: string;
  updated_at: string;
};

const templates: DotnetTemplate[] = [
  { label: "ASP.NET Core MVC", description: "Aplicação web com controllers e views", template: "mvc" },
  { label: "ASP.NET Core Web API", description: "API HTTP com ASP.NET Core", template: "webapi" },
  { label: "Blazor Web App", description: "Aplicação web interativa com Blazor", template: "blazor" },
  { label: "Aplicativo de Console", description: "Aplicação .NET para terminal", template: "console" },
  { label: "Biblioteca de Classes", description: "Biblioteca reutilizável .NET", template: "classlib" },
  { label: "Worker Service", description: "Serviço em segundo plano", template: "worker" },
  { label: "Projeto de Testes xUnit", description: "Testes automatizados", template: "xunit" }
];

async function runCommand(command: string, args: string[], cwd?: string, env?: NodeJS.ProcessEnv): Promise<string> {
  const { stdout, stderr } = await execFileAsync(command, args, {
    cwd,
    env: { ...process.env, ...env },
    windowsHide: true,
    maxBuffer: 8 * 1024 * 1024
  });
  return [stdout, stderr].filter(Boolean).join("\n").trim();
}

async function runDotnet(args: string[], cwd?: string): Promise<string> {
  return runCommand("dotnet", args, cwd);
}

async function getDotnetSdks(): Promise<string[]> {
  const output = await runDotnet(["--list-sdks"]);
  return output.split(/\r?\n/).map(line => line.trim()).filter(Boolean);
}

async function checkDotnet(): Promise<void> {
  try {
    const sdks = await getDotnetSdks();
    if (sdks.length === 0) {
      void vscode.window.showWarningMessage("Nenhum SDK .NET foi encontrado. Instale o SDK .NET e tente novamente.");
      return;
    }
    const preferred = sdks.filter(line => /^10\.|^11\./.test(line));
    const message = preferred.length
      ? "SDKs .NET 10/11 encontrados: " + preferred.join(", ")
      : "SDKs instalados: " + sdks.join(", ") + ". O Vibe Studio recomenda .NET 10 ou 11.";
    output.appendLine(message);
    output.show(true);
    void vscode.window.showInformationMessage(message);
  } catch (error) {
    const detail = error instanceof Error ? error.message : String(error);
    void vscode.window.showErrorMessage("Não foi possível executar dotnet: " + detail);
  }
}

async function chooseTargetFramework(): Promise<string | undefined> {
  let sdks: string[];
  try {
    sdks = await getDotnetSdks();
  } catch {
    void vscode.window.showErrorMessage("O SDK .NET não foi encontrado. Instale o .NET 10 ou 11 antes de criar um projeto.");
    return undefined;
  }
  const majors = [...new Set(sdks.map(line => Number(line.split(".")[0])).filter(n => n >= 9 && n <= 11))].sort((a, b) => b - a);
  if (majors.length === 0) {
    void vscode.window.showErrorMessage("É necessário instalar o SDK .NET 10 ou 11 para criar projetos com o Vibe Studio.");
    return undefined;
  }
  const choices = majors.map(major => ({
    label: " .NET " + major,
    description: "Target framework net" + major + ".0",
    value: "net" + major + ".0"
  }));
  const selected = await vscode.window.showQuickPick(choices, {
    title: "Framework de destino",
    placeHolder: "Selecione a versão do .NET"
  });
  return selected?.value;
}

async function createDotnetProject(): Promise<void> {
  const selected = await vscode.window.showQuickPick(
    templates.map(item => ({ label: item.label, description: item.description, template: item.template })),
    { title: "Vibe Studio — Novo projeto .NET", placeHolder: "Selecione o tipo de projeto" }
  );
  if (!selected) return;

  const framework = await chooseTargetFramework();
  if (!framework) return;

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
    void vscode.window.showWarningMessage("A pasta de destino já existe. Escolha outro nome ou local para evitar sobrescrever arquivos.");
    return;
  } catch (error) {
    if ((error as NodeJS.ErrnoException).code !== "ENOENT") {
      const detail = error instanceof Error ? error.message : String(error);
      void vscode.window.showErrorMessage("Não foi possível verificar a pasta de destino: " + detail);
      return;
    }
  }

  const confirm = await vscode.window.showWarningMessage(
    "Criar " + selected.label + " (" + framework + ") em " + outputDir + "?",
    { modal: true },
    "Criar projeto"
  );
  if (confirm !== "Criar projeto") return;

  await vscode.window.withProgress({
    location: vscode.ProgressLocation.Notification,
    title: "Criando projeto .NET " + name + "...",
    cancellable: false
  }, async () => {
    try {
      const result = await runDotnet(
        ["new", selected.template, "--name", name, "--output", outputDir, "--framework", framework],
        folders[0].fsPath
      );
      output.appendLine(result);
      output.appendLine("Projeto criado em: " + outputDir);
      output.show(true);
      const open = await vscode.window.showInformationMessage("Projeto .NET criado com sucesso.", "Abrir projeto");
      if (open === "Abrir projeto") {
        await vscode.commands.executeCommand("vscode.openFolder", vscode.Uri.file(outputDir), false);
      }
    } catch (error) {
      const detail = error instanceof Error ? error.message : String(error);
      output.appendLine(detail);
      output.show(true);
      void vscode.window.showErrorMessage("Falha ao criar projeto .NET: " + detail);
    }
  });
}

async function githubApi<T>(endpoint: string, token: string): Promise<T> {
  const response = await fetch("https://api.github.com" + endpoint, {
    headers: {
      Authorization: "Bearer " + token,
      Accept: "application/vnd.github+json",
      "X-GitHub-Api-Version": "2022-11-28"
    }
  });
  if (!response.ok) {
    const detail = await response.text();
    throw new Error("GitHub API (" + response.status + "): " + detail.slice(0, 500));
  }
  return await response.json() as T;
}

async function getGitHubRepositories(token: string): Promise<GitHubRepository[]> {
  const repositories: GitHubRepository[] = [];
  for (let page = 1; page <= 10; page++) {
    const batch = await githubApi<GitHubRepository[]>(
      "/user/repos?visibility=all&affiliation=owner,collaborator,organization_member&sort=updated&per_page=100&page=" + page,
      token
    );
    repositories.push(...batch);
    if (batch.length < 100) break;
  }
  return repositories;
}

async function cloneRepository(): Promise<void> {
  try {
    const session = await vscode.authentication.getSession(
      "github",
      ["repo", "read:user"],
      { createIfNone: true }
    );
    if (!session) return;

    await vscode.window.withProgress({
      location: vscode.ProgressLocation.Notification,
      title: "Carregando seus repositórios do GitHub...",
      cancellable: false
    }, async () => {
      const repositories = await getGitHubRepositories(session.accessToken);
      if (repositories.length === 0) {
        void vscode.window.showInformationMessage("Nenhum repositório foi encontrado nesta conta.");
        return;
      }

      const selected = await vscode.window.showQuickPick(
        repositories.map(repo => ({
          label: repo.full_name,
          description: (repo.private ? "Privado" : "Público") + (repo.description ? " · " + repo.description : ""),
          detail: "Atualizado em " + new Date(repo.updated_at).toLocaleDateString(),
          repository: repo
        })),
        {
          title: "Clonar repositório do GitHub",
          placeHolder: "Pesquise e selecione um repositório público ou privado",
          matchOnDescription: true,
          matchOnDetail: true
        }
      );
      if (!selected) return;

      const parents = await vscode.window.showOpenDialog({
        title: "Escolha onde salvar " + selected.repository.name,
        canSelectFiles: false,
        canSelectFolders: true,
        canSelectMany: false,
        openLabel: "Clonar aqui"
      });
      if (!parents?.[0]) return;

      const destination = path.join(parents[0].fsPath, selected.repository.name);
      try {
        await access(destination);
        void vscode.window.showWarningMessage("Já existe uma pasta com esse nome no local selecionado.");
        return;
      } catch (error) {
        if ((error as NodeJS.ErrnoException).code !== "ENOENT") {
          throw error;
        }
      }

      const confirm = await vscode.window.showWarningMessage(
        "Clonar " + selected.repository.full_name + (selected.repository.private ? " (privado)" : " (público)") + " para " + destination + "?",
        { modal: true },
        "Clonar repositório"
      );
      if (confirm !== "Clonar repositório") return;

      const basic = Buffer.from("x-access-token:" + session.accessToken, "utf8").toString("base64");
      const gitEnv: NodeJS.ProcessEnv = selected.repository.private
        ? {
            GIT_CONFIG_COUNT: "1",
            GIT_CONFIG_KEY_0: "http.https://github.com/.extraheader",
            GIT_CONFIG_VALUE_0: "AUTHORIZATION: basic " + basic,
            GIT_TERMINAL_PROMPT: "0"
          }
        : { GIT_TERMINAL_PROMPT: "0" };

      await vscode.window.withProgress({
        location: vscode.ProgressLocation.Notification,
        title: "Clonando " + selected.repository.full_name + "...",
        cancellable: false
      }, async () => {
        try {
          const result = await runCommand("git", ["clone", "--progress", selected.repository.clone_url, destination], parents[0].fsPath, gitEnv);
          output.appendLine(result || "Clone concluído.");
          output.appendLine("Repositório: " + selected.repository.full_name);
          output.show(true);
          const open = await vscode.window.showInformationMessage("Repositório clonado com sucesso.", "Abrir projeto");
          if (open === "Abrir projeto") {
            await vscode.commands.executeCommand("vscode.openFolder", vscode.Uri.file(destination), false);
          }
        } catch (error) {
          const detail = error instanceof Error ? error.message : String(error);
          output.appendLine("Falha no clone: " + detail);
          output.show(true);
          void vscode.window.showErrorMessage("Não foi possível clonar o repositório: " + detail);
        }
      });
    });
  } catch (error) {
    const detail = error instanceof Error ? error.message : String(error);
    void vscode.window.showErrorMessage("Falha na autenticação ou consulta ao GitHub: " + detail);
  }
}

async function runDotnetTask(): Promise<void> {
  const folder = vscode.workspace.workspaceFolders?.[0];
  if (!folder) {
    void vscode.window.showWarningMessage("Abra uma pasta ou projeto .NET antes de executar uma tarefa.");
    return;
  }
  const selected = await vscode.window.showQuickPick([
    { label: "Restaurar pacotes", description: "dotnet restore", args: ["restore"] },
    { label: "Compilar", description: "dotnet build", args: ["build"] },
    { label: "Executar testes", description: "dotnet test", args: ["test"] },
    { label: "Executar aplicação", description: "dotnet run", args: ["run"] }
  ], { title: "Tarefas .NET", placeHolder: "Selecione uma operação" });
  if (!selected) return;

  await vscode.window.withProgress({
    location: vscode.ProgressLocation.Notification,
    title: "Executando dotnet " + selected.args[0] + "...",
    cancellable: false
  }, async () => {
    try {
      const result = await runDotnet(selected.args, folder.uri.fsPath);
      output.appendLine("$ dotnet " + selected.args.join(" "));
      output.appendLine(result || "Concluído sem mensagens.");
      output.show(true);
      void vscode.window.showInformationMessage("dotnet " + selected.args[0] + " concluído.");
    } catch (error) {
      const detail = error instanceof Error ? error.message : String(error);
      output.appendLine("$ dotnet " + selected.args.join(" "));
      output.appendLine(detail);
      output.show(true);
      void vscode.window.showErrorMessage("Falha em dotnet " + selected.args[0] + ": " + detail);
    }
  });
}

export function activate(context: vscode.ExtensionContext): void {
  context.subscriptions.push(
    output,
    vscode.commands.registerCommand("vibeStudio.createDotnetProject", createDotnetProject),
    vscode.commands.registerCommand("vibeStudio.checkDotnet", checkDotnet),
    vscode.commands.registerCommand("vibeStudio.cloneRepository", cloneRepository),
    vscode.commands.registerCommand("vibeStudio.dotnetTask", runDotnetTask)
  );
}

export function deactivate(): void {
  output.dispose();
}
