import * as vscode from "vscode";
import { execFile } from "node:child_process";
import { promisify } from "node:util";
import * as path from "node:path";
import { access } from "node:fs/promises";
import { randomBytes } from "node:crypto";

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
  let sdks: string[] = [];
  try {
    sdks = await getDotnetSdks();
  } catch {
    // Exibe as duas versões suportadas mesmo quando o SDK ainda não está instalado.
  }

  const installedMajors = new Set(
    sdks.map(line => Number(line.split(".")[0])).filter(n => n === 10 || n === 11)
  );
  const choices = ([11, 10] as const).map(major => {
    const installed = installedMajors.has(major);
    return {
      label: ".NET " + major,
      description: installed
        ? "SDK instalado · Target framework net" + major + ".0"
        : "SDK não detectado · será necessário instalar",
      detail: "net" + major + ".0",
      value: "net" + major + ".0",
      installed
    };
  });

  const selected = await vscode.window.showQuickPick(choices, {
    title: "Framework de destino",
    placeHolder: "Selecione .NET 11 ou .NET 10"
  });
  if (!selected) return undefined;

  if (!selected.installed) {
    const action = await vscode.window.showWarningMessage(
      "O SDK " + selected.label + " não está instalado. Instale-o antes de criar o projeto com " + selected.value + ".",
      "Baixar SDK",
      "Cancelar"
    );
    if (action === "Baixar SDK") {
      await vscode.env.openExternal(vscode.Uri.parse(
        selected.value === "net11.0"
          ? "https://dotnet.microsoft.com/download/dotnet/11.0"
          : "https://dotnet.microsoft.com/download/dotnet/10.0"
      ));
    }
    return undefined;
  }

  return selected.value;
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

    const repositories = await vscode.window.withProgress({
      location: vscode.ProgressLocation.Notification,
      title: "Carregando seus repositórios do GitHub...",
      cancellable: false
    }, async () => await getGitHubRepositories(session.accessToken));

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
      if ((error as NodeJS.ErrnoException).code !== "ENOENT") throw error;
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

  const terminal = vscode.window.createTerminal({
    name: "Vibe Studio — .NET",
    cwd: folder.uri.fsPath
  });
  terminal.show(true);
  terminal.sendText("dotnet " + selected.args.join(" "));
}

async function openDotnetDownloads(): Promise<void> {
  await vscode.env.openExternal(vscode.Uri.parse("https://dotnet.microsoft.com/download"));
}


async function installPortuguesePack(): Promise<void> {
  try {
    await vscode.commands.executeCommand(
      "workbench.extensions.installExtension",
      "MS-CEINTL.vscode-language-pack-pt-BR"
    );
    const configure = await vscode.window.showInformationMessage(
      "Pacote Português (Brasil) instalado. Configure o idioma de exibição para pt-BR e reinicie o Vibe Studio.",
      "Configurar idioma"
    );
    if (configure === "Configurar idioma") {
      await vscode.commands.executeCommand("workbench.action.configureLocale");
    }
  } catch (error) {
    const detail = error instanceof Error ? error.message : String(error);
    void vscode.window.showErrorMessage("Não foi possível instalar o pacote de idioma: " + detail);
  }
}

async function findCsharpTools(): Promise<void> {
  await vscode.commands.executeCommand(
    "workbench.extensions.search",
    "@id:jakubkozera.csharp-dev-tools"
  );
}


let welcomePanel: vscode.WebviewPanel | undefined;

function openWelcomePage(): void {
  if (welcomePanel) {
    welcomePanel.reveal(vscode.ViewColumn.One);
    return;
  }

  welcomePanel = vscode.window.createWebviewPanel(
    "vibeStudio.home",
    "Vibe Studio",
    vscode.ViewColumn.One,
    { enableScripts: true, retainContextWhenHidden: false }
  );

  const nonce = randomBytes(16).toString("base64");
  const html = String.raw`<!DOCTYPE html>
<html lang="pt-BR">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1.0">
<meta http-equiv="Content-Security-Policy" content="default-src 'none'; style-src 'unsafe-inline'; img-src CSP_SOURCE; script-src 'nonce-NONCE';">
<title>Vibe Studio</title>
<style>
:root{color-scheme:dark;--bg:#17151f;--panel:#211d2b;--panel2:#292338;--line:#3a3249;--text:#f5f2fb;--muted:#aaa1b9;--accent:#a78bfa}
*{box-sizing:border-box}body{margin:0;background:radial-gradient(ellipse at 18% 0%,#30234b 0%,var(--bg) 48%);color:var(--text);font:14px Inter,Segoe UI,Arial,sans-serif}
main{max-width:1050px;margin:0 auto;padding:48px 42px 56px}
header{display:flex;align-items:center;gap:18px;margin-bottom:44px}
.logo{width:64px;height:64px;border-radius:18px;box-shadow:0 12px 36px #0006}
h1{font-size:32px;letter-spacing:-.8px;margin:0 0 6px;font-weight:650}
.subtitle{color:var(--muted);font-size:14px}
.section{font-size:12px;text-transform:uppercase;letter-spacing:1.5px;color:var(--muted);margin:30px 0 14px}
.grid{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:14px}
.card{background:linear-gradient(145deg,var(--panel2),var(--panel));border:1px solid var(--line);border-radius:12px;padding:19px;text-align:left;color:var(--text);min-height:128px;cursor:pointer;transition:border-color .15s,transform .15s}
.card:hover{border-color:var(--accent);transform:translateY(-2px)}
.card .icon{display:inline-flex;width:34px;height:34px;align-items:center;justify-content:center;border-radius:9px;background:#8b5cf633;color:#c4b5fd;font-size:18px;margin-bottom:13px}
.card strong{display:block;font-size:14px;margin-bottom:6px}
.card span:last-child{display:block;color:var(--muted);font-size:12px;line-height:1.45}
.secondary{display:flex;gap:10px;flex-wrap:wrap}
.secondary button{border:1px solid var(--line);border-radius:8px;padding:10px 13px;background:#211d2b;color:var(--text);cursor:pointer}
.secondary button:hover{border-color:var(--accent)}
footer{margin-top:42px;padding-top:18px;border-top:1px solid var(--line);color:var(--muted);font-size:12px;display:flex;justify-content:space-between;gap:12px;flex-wrap:wrap}
@media(max-width:760px){main{padding:28px 20px}.grid{grid-template-columns:repeat(2,minmax(0,1fr))}h1{font-size:26px}}
@media(max-width:480px){.grid{grid-template-columns:1fr}}
</style>
</head>
<body>
<main>
<header>
<img class="logo" src="vibe-logo" alt="Vibe Studio">
<div><h1>Vibe Studio</h1><div class="subtitle">Seu ambiente de desenvolvimento. Seus projetos. Seu fluxo de trabalho.</div></div>
</header>
<div class="section">Começar</div>
<div class="grid">
<button class="card" data-command="vibeStudio.cloneRepository"><span class="icon">⑂</span><strong>Clonar repositório</strong><span>Escolha projetos públicos ou privados diretamente da sua conta GitHub.</span></button>
<button class="card" data-command="vibeStudio.createDotnetProject"><span class="icon">＋</span><strong>Criar projeto .NET</strong><span>Console, MVC, Web API, Blazor, Worker, biblioteca e testes.</span></button>
<button class="card" data-command="workbench.action.files.openFolder"><span class="icon">▣</span><strong>Abrir projeto ou pasta</strong><span>Continue trabalhando em um projeto que já está no computador.</span></button>
<button class="card" data-command="workbench.action.openRecent"><span class="icon">◷</span><strong>Projetos recentes</strong><span>Volte rapidamente aos diretórios e soluções usados recentemente.</span></button>
<button class="card" data-command="vibeStudio.askAi"><span class="icon">✦</span><strong>Vibe AI</strong><span>Peça explicações, sugestões e ajuda com seu código.</span></button>
<button class="card" data-command="vibeStudio.findCsharpTools"><span class="icon">C#</span><strong>Ferramentas C# e .NET</strong><span>Instale suporte de linguagem, Solution Explorer, NuGet e depuração.</span></button>
</div>
<div class="section">Configuração do ambiente</div>
<div class="secondary">
<button data-command="vibeStudio.checkDotnet">Verificar SDKs .NET</button>
<button data-command="vibeStudio.openDotnetDownloads">Baixar .NET</button>
<button data-command="vibeStudio.installPortuguesePack">Idioma Português (Brasil)</button>
<button data-command="vibeStudio.configureAi">Configurar Vibe AI</button>
<button data-command="workbench.view.extensions">Explorar extensões</button>
</div>
<footer><span>Vibe Studio · Distribuição baseada em Code - OSS</span><span>Linux Mint · Zorin OS · Windows</span></footer>
</main>
<script nonce="NONCE">
const vscode = acquireVsCodeApi();
document.querySelectorAll("[data-command]").forEach((button) => {
  button.addEventListener("click", () => vscode.postMessage({ command: button.dataset.command }));
});
</script>
</body>
</html>`;

  welcomePanel.webview.html = html
    .replaceAll("NONCE", nonce)
    .replace("CSP_SOURCE", welcomePanel.webview.cspSource)
    .replace("vibe-logo", welcomePanel.webview.asWebviewUri(vscode.Uri.joinPath(extensionContext.extensionUri, "media", "vibe-studio.svg")).toString());

  const allowed = new Set([
    "vibeStudio.cloneRepository",
    "vibeStudio.createDotnetProject",
    "workbench.action.files.openFolder",
    "workbench.action.openRecent",
    "vibeStudio.askAi",
    "vibeStudio.findCsharpTools",
    "vibeStudio.checkDotnet",
    "vibeStudio.openDotnetDownloads",
    "vibeStudio.installPortuguesePack",
    "vibeStudio.configureAi",
    "workbench.view.extensions"
  ]);
  welcomePanel.webview.onDidReceiveMessage(async message => {
    if (typeof message?.command !== "string" || !allowed.has(message.command)) return;
    await vscode.commands.executeCommand(message.command);
  });
  welcomePanel.onDidDispose(() => { welcomePanel = undefined; });
}

let extensionContext: vscode.ExtensionContext;

function validateAiEndpoint(value: string): string | undefined {
  try {
    const url = new URL(value);
    const local = url.hostname === "localhost" || url.hostname === "127.0.0.1" || url.hostname === "::1";
    if (url.protocol !== "https:" && !(local && url.protocol === "http:")) {
      return "Use HTTPS. HTTP só é permitido para serviços locais.";
    }
    return undefined;
  } catch {
    return "Informe uma URL válida, incluindo https://.";
  }
}

async function configureAi(): Promise<void> {
  const config = vscode.workspace.getConfiguration("vibeStudio.ai");
  const endpoint = await vscode.window.showInputBox({
    title: "Vibe AI — Endpoint do provedor",
    prompt: "Informe um endpoint compatível com OpenAI Chat Completions.",
    value: config.get<string>("endpoint", ""),
    validateInput: validateAiEndpoint
  });
  if (endpoint === undefined) return;

  const model = await vscode.window.showInputBox({
    title: "Vibe AI — Modelo",
    prompt: "Informe o identificador exato do modelo no seu provedor.",
    value: config.get<string>("model", ""),
    validateInput: value => value.trim() ? undefined : "O identificador do modelo é obrigatório."
  });
  if (!model) return;

  const key = await vscode.window.showInputBox({
    title: "Vibe AI — Chave de API",
    prompt: "A chave será guardada no armazenamento seguro do VS Code. Deixe vazio para manter a chave existente.",
    password: true,
    ignoreFocusOut: true
  });
  if (key === undefined) return;

  await config.update("endpoint", endpoint.trim(), vscode.ConfigurationTarget.Global);
  await config.update("model", model.trim(), vscode.ConfigurationTarget.Global);
  if (key.trim()) {
    await extensionContext.secrets.store("vibeStudio.ai.apiKey", key.trim());
  }
  void vscode.window.showInformationMessage("Configuração do Vibe AI salva. A chave não é armazenada nas configurações de texto.");
}

async function askAi(): Promise<void> {
  const config = vscode.workspace.getConfiguration("vibeStudio.ai");
  const endpoint = config.get<string>("endpoint", "").trim();
  const model = config.get<string>("model", "").trim();
  const apiKey = await extensionContext.secrets.get("vibeStudio.ai.apiKey");

  if (!endpoint || !model || !apiKey) {
    const configure = await vscode.window.showWarningMessage(
      "Configure o provedor, o modelo e a chave de API antes de usar o Vibe AI.",
      "Configurar agora"
    );
    if (configure === "Configurar agora") await configureAi();
    return;
  }
  const endpointError = validateAiEndpoint(endpoint);
  if (endpointError) {
    void vscode.window.showErrorMessage("Endpoint do Vibe AI inválido: " + endpointError);
    return;
  }

  const prompt = await vscode.window.showInputBox({
    title: "Vibe AI",
    prompt: "Descreva o problema, peça uma explicação ou solicite ajuda com código.",
    placeHolder: "Ex.: Explique este erro e proponha uma correção..."
  });
  if (!prompt?.trim()) return;

  let userContent = prompt.trim();
  const editor = vscode.window.activeTextEditor;
  const selectedCode = editor?.document.getText(editor.selection).trim();
  if (selectedCode) {
    const include = await vscode.window.showWarningMessage(
      "A seleção atual será enviada ao provedor de IA junto com sua pergunta. Não inclua senhas, tokens ou dados privados.",
      { modal: true },
      "Enviar seleção"
    );
    if (include === "Enviar seleção") {
      userContent += "\n\nCódigo selecionado:\n" + selectedCode;
    }
  }

  await vscode.window.withProgress({
    location: vscode.ProgressLocation.Notification,
    title: "Vibe AI está analisando sua solicitação...",
    cancellable: false
  }, async () => {
    try {
      const response = await fetch(endpoint, {
        method: "POST",
        headers: {
          Authorization: "Bearer " + apiKey,
          "Content-Type": "application/json"
        },
        body: JSON.stringify({
          model,
          messages: [
            {
              role: "system",
              content: "Você é o Vibe AI, assistente de programação integrado ao Vibe Studio. Responda em português brasileiro, seja preciso e apresente código completo quando solicitado. Nunca afirme que executou código ou alterou arquivos se isso não ocorreu."
            },
            { role: "user", content: userContent }
          ]
        }),
        signal: AbortSignal.timeout(120000)
      });

      const raw = await response.text();
      if (!response.ok) {
        throw new Error("O provedor respondeu HTTP " + response.status + ": " + raw.slice(0, 1200));
      }

      const data = JSON.parse(raw) as {
        choices?: Array<{ message?: { content?: string | Array<{ text?: string }> } }>;
        error?: { message?: string };
      };
      const content = data.choices?.[0]?.message?.content;
      const answer = typeof content === "string"
        ? content
        : Array.isArray(content)
          ? content.map(part => part.text ?? "").join("\n")
          : "";

      if (!answer.trim()) {
        throw new Error(data.error?.message ?? "O provedor não retornou conteúdo no formato Chat Completions.");
      }

      output.appendLine("════════ Vibe AI ════════");
      output.appendLine("Modelo: " + model);
      output.appendLine("");
      output.appendLine(answer.trim());
      output.appendLine("");
      output.show(true);
      void vscode.window.showInformationMessage("Resposta do Vibe AI recebida. Consulte o painel de saída Vibe Studio.");
    } catch (error) {
      const detail = error instanceof Error ? error.message : String(error);
      output.appendLine("Erro no Vibe AI: " + detail);
      output.show(true);
      void vscode.window.showErrorMessage("Falha na solicitação ao Vibe AI: " + detail);
    }
  });
}

export function activate(context: vscode.ExtensionContext): void {
  extensionContext = context;
  context.subscriptions.push(
    output,
    vscode.commands.registerCommand("vibeStudio.createDotnetProject", createDotnetProject),
    vscode.commands.registerCommand("vibeStudio.checkDotnet", checkDotnet),
    vscode.commands.registerCommand("vibeStudio.cloneRepository", cloneRepository),
    vscode.commands.registerCommand("vibeStudio.dotnetTask", runDotnetTask),
    vscode.commands.registerCommand("vibeStudio.openDotnetDownloads", openDotnetDownloads),
    vscode.commands.registerCommand("vibeStudio.configureAi", configureAi),
    vscode.commands.registerCommand("vibeStudio.askAi", askAi),
    vscode.commands.registerCommand("vibeStudio.findCsharpTools", findCsharpTools),
    vscode.commands.registerCommand("vibeStudio.installPortuguesePack", installPortuguesePack),
    vscode.commands.registerCommand("vibeStudio.openWelcomePage", openWelcomePage)
  );
  if (!vscode.workspace.workspaceFolders?.length) {
    openWelcomePage();
  }
}

export function deactivate(): void {
  welcomePanel?.dispose();
  output.dispose();
}
