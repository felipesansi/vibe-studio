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


async function getScaffoldProject(): Promise<vscode.Uri | undefined> {
  const projects = await vscode.workspace.findFiles("**/*.csproj", "**/{bin,obj,node_modules}/**", 100);
  if (!projects.length) { void vscode.window.showWarningMessage("Nenhum projeto .csproj foi encontrado. Abra uma pasta de projeto .NET."); return undefined; }
  if (projects.length === 1) return projects[0];
  const selected = await vscode.window.showQuickPick(projects.map(uri => ({ label: vscode.workspace.asRelativePath(uri), uri })), { title: "Selecione o projeto .NET" });
  return selected?.uri;
}

async function searchDotnetScaffold(): Promise<void> {
  const uri = await getScaffoldProject(); if (!uri) return;
  await vscode.window.withProgress({ location: vscode.ProgressLocation.Notification, title: "Pesquisando Scaffold necessário...", cancellable: false }, async () => {
    try {
      const source = Buffer.from(await vscode.workspace.fs.readFile(uri)).toString("utf8");
      const tfm = source.match(/<TargetFrameworks?>([^<]+)<\/TargetFrameworks?>/i)?.[1]?.trim() ?? "não identificado";
      const tools = await runDotnet(["tool", "list", "--global"]).catch(() => "");
      const toolInstalled = /dotnet-aspnet-codegenerator/i.test(tools);
      const packageInstalled = /Microsoft\.VisualStudio\.Web\.CodeGeneration\.Design/i.test(source);
      const sdks = await getDotnetSdks();
      const templates = await runDotnet(["new", "list"]).catch(() => "");
      const matches = templates.split(/\r?\n/).filter(line => /aspnet|mvc|webapi|razor|blazor/i.test(line)).slice(0, 12);
      const report = ["Projeto: " + vscode.workspace.asRelativePath(uri), "Framework: " + tfm, "SDKs instalados: " + (sdks.join(", ") || "nenhum"), "Gerador dotnet-aspnet-codegenerator: " + (toolInstalled ? "instalado" : "ausente"), "Pacote Web.CodeGeneration.Design: " + (packageInstalled ? "instalado" : "ausente"), "Templates .NET encontrados:", ...(matches.length ? matches : ["nenhum template ASP.NET detectado"])].join("\n");
      output.appendLine("=== Diagnóstico de Scaffold ===\n" + report); output.show(true);
      const action = await vscode.window.showInformationMessage(report, ...(!toolInstalled || !packageInstalled ? ["Instalar dependências"] : ["Gerar Scaffold"]));
      if (action === "Instalar dependências") await installDotnetScaffold();
      else if (action === "Gerar Scaffold") await createDotnetScaffold();
    } catch (error) { const detail = error instanceof Error ? error.message : String(error); void vscode.window.showErrorMessage("Falha ao pesquisar Scaffold: " + detail); }
  });
}

async function installDotnetScaffold(): Promise<void> {
  const uri = await getScaffoldProject(); if (!uri) return;
  const folder = vscode.workspace.getWorkspaceFolder(uri)?.uri.fsPath; if (!folder) return;
  const source = Buffer.from(await vscode.workspace.fs.readFile(uri)).toString("utf8");
  const tfm = source.match(/<TargetFrameworks?>([^<]+)<\/TargetFrameworks?>/i)?.[1]?.trim() ?? "";
  const major = Number(tfm.match(/net(\d+)/i)?.[1] ?? 0);
  if (![10, 11].includes(major)) { void vscode.window.showWarningMessage("A instalação automática do Scaffold está configurada para .NET 10 e .NET 11. Framework detectado: " + (tfm || "não identificado")); return; }
  const confirm = await vscode.window.showWarningMessage("Instalar o gerador ASP.NET Core e o pacote Web.CodeGeneration.Design " + major + ".x em " + vscode.workspace.asRelativePath(uri) + "?", { modal: true }, "Instalar");
  if (confirm !== "Instalar") return;
  await vscode.window.withProgress({ location: vscode.ProgressLocation.Notification, title: "Instalando ferramentas de Scaffold...", cancellable: false }, async () => {
    try {
      const tools = await runDotnet(["tool", "list", "--global"]).catch(() => "");
      const toolArgs = /dotnet-aspnet-codegenerator/i.test(tools) ? ["tool", "update", "--global", "dotnet-aspnet-codegenerator", "--version", major + ".*"] : ["tool", "install", "--global", "dotnet-aspnet-codegenerator", "--version", major + ".*"];
      output.appendLine(await runDotnet(toolArgs, folder));
      if (!/Microsoft\.VisualStudio\.Web\.CodeGeneration\.Design/i.test(source)) output.appendLine(await runDotnet(["add", uri.fsPath, "package", "Microsoft.VisualStudio.Web.CodeGeneration.Design", "--version", major + ".*"], folder));
      output.show(true); void vscode.window.showInformationMessage("Dependências de Scaffold instaladas. Pesquise novamente para atualizar o diagnóstico.");
    } catch (error) { const detail = error instanceof Error ? error.message : String(error); output.appendLine(detail); output.show(true); void vscode.window.showErrorMessage("Não foi possível instalar o Scaffold: " + detail); }
  });
}

async function openProjectTerminal(resource?: vscode.Uri): Promise<void> {
  const selected = resource ?? vscode.workspace.workspaceFolders?.[0]?.uri;
  if (!selected) {
    void vscode.window.showWarningMessage("Abra uma pasta ou selecione uma pasta no Explorador.");
    return;
  }

  let cwd = selected.fsPath;
  try {
    const stat = await vscode.workspace.fs.stat(selected);
    if (!(stat.type & vscode.FileType.Directory)) cwd = path.dirname(cwd);
  } catch {
    cwd = path.dirname(cwd);
  }

  const terminal = vscode.window.createTerminal({
    name: "Vibe Studio — " + path.basename(cwd),
    cwd
  });
  terminal.show();
}

async function createDotnetArea(resource?: vscode.Uri): Promise<void> {
  const root = (resource ? vscode.workspace.getWorkspaceFolder(resource) : undefined) ?? vscode.workspace.workspaceFolders?.[0];
  if (!root) { void vscode.window.showWarningMessage("Abra uma solução ou projeto ASP.NET Core antes de criar uma Area."); return; }
  const projectFiles = await vscode.workspace.findFiles(new vscode.RelativePattern(root, "**/*.csproj"), "**/{bin,obj,node_modules}/**", 30);
  if (!projectFiles.length) { void vscode.window.showWarningMessage("Nenhum projeto .csproj foi encontrado na pasta aberta."); return; }
  const project = projectFiles.length === 1 ? projectFiles[0] : await vscode.window.showQuickPick(projectFiles.map(uri => ({label: vscode.workspace.asRelativePath(uri), uri})), {title:"Selecione o projeto ASP.NET Core"});
  if (!project) return;
  const projectUri = "uri" in project ? project.uri : project;
  const areaName = await vscode.window.showInputBox({title:"Nome da Area", value:"Admin", prompt:"Ex.: Admin, Identity, Financeiro", validateInput:value => /^[A-Za-z_][A-Za-z0-9_]*$/.test(value) ? undefined : "Use letras, números e _; comece com letra ou _."});
  if (!areaName) return;
  const template = await vscode.window.showQuickPick([
    {label:"Area MVC completa", description:"HomeController, Index, Views/Shared, _ViewImports e _ViewStart", value:"full"},
    {label:"Area MVC vazia", description:"Estrutura Controllers, Views e Models", value:"empty"},
    {label:"Controller MVC + Views CRUD", description:"Gerar CRUD com Model e DbContext usando aspnet-codegenerator", value:"crud"},
    {label:"Controller MVC vazio", description:"Criar controller inicial dentro da Area", value:"controller"},
    {label:"Controller de API", description:"Criar endpoint REST dentro da Area", value:"api"}
  ], {title:"Vibe Studio — Criar Area", placeHolder:"Escolha o modelo de Area"});
  if (!template) return;
  let controllerName = "Home";
  let modelName = "";
  let dbContext = "";
  if (template.value === "crud" || template.value === "controller" || template.value === "api") {
    controllerName = (await vscode.window.showInputBox({title:"Nome do Controller (sem sufixo Controller)",value:template.value==="crud"?"Produtos":"Home",validateInput:v=>/^[A-Za-z_][A-Za-z0-9_]*$/.test(v)?undefined:"Nome inválido."})) ?? "";
    if (!controllerName) return;
  }
  if (template.value === "crud") {
    modelName = (await vscode.window.showInputBox({title:"Model existente",value:"Produto"})) ?? "";
    if (!modelName) return;
    dbContext = (await vscode.window.showInputBox({title:"DbContext existente",value:"AppDbContext"})) ?? "";
    if (!dbContext) return;
  }
  const areaRoot = vscode.Uri.joinPath(vscode.Uri.file(path.dirname(projectUri.fsPath)), "Areas", areaName);
  const files: Array<{relative:string; content:string}> = [
    {relative:"Models/.gitkeep",content:""},
    {relative:"Views/Shared/_ViewImports.cshtml",content:"@using " + root.name + "\n@addTagHelper *, Microsoft.AspNetCore.Mvc.TagHelpers\n"},
    {relative:"Views/Shared/_ViewStart.cshtml",content:"@{\n    Layout = \"_Layout\";\n}\n"}
  ];
  if (template.value === "full") {
    files.push({relative:"Controllers/HomeController.cs",content:"using Microsoft.AspNetCore.Mvc;\n\nnamespace " + root.name + ".Areas." + areaName + ".Controllers;\n\n[Area(\"" + areaName + "\")]\npublic class HomeController : Controller\n{\n    public IActionResult Index() => View();\n}\n"});
    files.push({relative:"Views/Home/Index.cshtml",content:"@{\n    ViewData[\"Title\"] = \"" + areaName + "\";\n}\n<h1>" + areaName + "</h1>\n<p>Area criada pelo Vibe Studio.</p>\n"});
  } else if (template.value === "controller") {
    files.push({relative:"Controllers/" + controllerName + "Controller.cs",content:"using Microsoft.AspNetCore.Mvc;\n\nnamespace " + root.name + ".Areas." + areaName + ".Controllers;\n\n[Area(\"" + areaName + "\")]\npublic class " + controllerName + "Controller : Controller\n{\n    public IActionResult Index() => View();\n}\n"});
    files.push({relative:"Views/" + controllerName + "/Index.cshtml",content:"<h1>" + controllerName + "</h1>\n"});
  } else if (template.value === "api") {
    files.push({relative:"Controllers/" + controllerName + "Controller.cs",content:"using Microsoft.AspNetCore.Mvc;\n\nnamespace " + root.name + ".Areas." + areaName + ".Controllers;\n\n[Area(\"" + areaName + "\")]\n[ApiController]\n[Route(\"api/[area]/[controller]\")]\npublic class " + controllerName + "Controller : ControllerBase\n{\n    [HttpGet]\n    public IActionResult Get() => Ok(Array.Empty<object>());\n}\n"});
  }
  if (template.value === "empty") files.push({relative:"README.md",content:"# Area " + areaName + "\n\nEstrutura MVC da Area " + areaName + ".\n"});
  if (template.value === "crud") {
    const outputDir = "Areas/" + areaName + "/Controllers";
    const confirmCrud = await vscode.window.showWarningMessage("O gerador ASP.NET Core criará o CRUD da Area " + areaName + " para " + modelName + "?",{modal:true},"Gerar CRUD");
    if (confirmCrud !== "Gerar CRUD") return;
    try {
      await runDotnet(["aspnet-codegenerator","controller","-name",controllerName+"Controller","-m",modelName,"-dc",dbContext,"-outDir",outputDir,"--useDefaultLayout","--referenceScriptLibraries"],path.dirname(projectUri.fsPath));
      output.appendLine("CRUD da Area solicitado. Verifique se o gerador respeitou a estrutura de Views da Area.");
      output.show(true);
      await vscode.commands.executeCommand("workbench.files.action.refreshFilesExplorer");
      return;
    } catch(error) {
      void vscode.window.showErrorMessage("Falha no Scaffold CRUD da Area: "+(error instanceof Error?error.message:String(error)));
      return;
    }
  }
  const overwrite = await vscode.window.showWarningMessage("Criar a Area " + areaName + " em " + vscode.workspace.asRelativePath(projectUri) + "?",{modal:true},"Criar Area");
  if (overwrite !== "Criar Area") return;
  try {
    for (const item of files) {
      const target = vscode.Uri.joinPath(areaRoot,...item.relative.split("/"));
      try { await vscode.workspace.fs.stat(target); void vscode.window.showWarningMessage("Arquivo já existe; operação cancelada para não sobrescrever: "+item.relative); return; }
      catch(error) { if ((error as vscode.FileSystemError).code !== "FileNotFound") throw error; }
    }
    for (const item of files) {
      const target = vscode.Uri.joinPath(areaRoot,...item.relative.split("/"));
      await vscode.workspace.fs.createDirectory(vscode.Uri.file(path.dirname(target.fsPath)));
      await vscode.workspace.fs.writeFile(target,Buffer.from(item.content,"utf8"));
    }
    await vscode.commands.executeCommand("workbench.files.action.refreshFilesExplorer");
    void vscode.window.showInformationMessage("Area " + areaName + " criada. Confira o mapeamento de rotas de Areas no Program.cs.");
  } catch(error) { void vscode.window.showErrorMessage("Não foi possível criar a Area: "+(error instanceof Error?error.message:String(error))); }
}

async function createDotnetScaffold(): Promise<void> {
  const uri = await getScaffoldProject(); if (!uri) return;
  const folder = vscode.workspace.getWorkspaceFolder(uri)?.uri.fsPath; if (!folder) return;
  const kind = await vscode.window.showQuickPick([
    { label: "Controller MVC + Views CRUD", value: "controller", description: "Controller, Create, Edit, Details, Delete e Index com Entity Framework" },
    { label: "Controller MVC vazio", value: "emptycontroller", description: "Controller MVC sem ações ou Views" },
    { label: "API Controller", value: "api", description: "Controller REST para ASP.NET Core Web API" },
    { label: "Razor Page CRUD", value: "razorpage", description: "Páginas Razor com operações CRUD" },
    { label: "ASP.NET Core Identity", value: "identity", description: "Login, Registro, Logout e gerenciamento de conta" },
    { label: "Area ASP.NET Core", value: "area", description: "Criar estrutura de uma área MVC" }
  ], { title: "Gerar Scaffold C# / .NET" });
  if (!kind) return;
  let name = "";
  if (kind.value !== "identity") { name = (await vscode.window.showInputBox({ title: "Nome do componente", value: kind.value === "razorpage" ? "Index" : kind.value === "area" ? "Admin" : "ProdutosController", validateInput: value => /^[A-Za-z_][A-Za-z0-9_]*$/.test(value) ? undefined : "Use letras, números e _; comece com letra ou _." })) ?? ""; if (!name) return; }
  const model = (await vscode.window.showInputBox({ title: "Model (opcional)", prompt: "Ex.: Produto. Necessário para geração CRUD.", placeHolder: "Produto" })) ?? "";
  const dbContext = (await vscode.window.showInputBox({ title: "DbContext (opcional)", prompt: kind.value === "identity" ? "Informe o DbContext obrigatório para Identity." : "Ex.: AppDbContext", placeHolder: "AppDbContext", validateInput: value => kind.value === "identity" && !value.trim() ? "DbContext é obrigatório para Identity." : undefined })) ?? "";
  if (kind.value === "identity" && !dbContext) return;
  const outputDir = (await vscode.window.showInputBox({ title: "Pasta de saída relativa ao projeto", value: kind.value === "razorpage" ? "Pages" : "Controllers" })) ?? "";
  if (outputDir.startsWith("/") || outputDir.split(/[\\/]/).includes("..")) { void vscode.window.showWarningMessage("A pasta de saída deve permanecer dentro do projeto."); return; }
  const args = ["aspnet-codegenerator"];
  if (kind.value === "identity") args.push("identity", "-dc", dbContext, "--files", "Account.Login;Account.Register;Account.Logout;Account.Manage");
  else if (kind.value === "area") args.push("area", "-name", name, "-outDir", outputDir || "Areas");
  else { args.push(kind.value === "razorpage" ? "razorpage" : "controller", "-name", name, "-outDir", outputDir || (kind.value === "razorpage" ? "Pages" : "Controllers")); if (kind.value === "api") args.push("-api"); if (kind.value === "emptycontroller") args.push("--noViews"); if (model) args.push("-m", model); if (dbContext) args.push("-dc", dbContext); if (kind.value === "controller" && model && dbContext) args.push("--useDefaultLayout", "--referenceScriptLibraries"); }
  const confirm = await vscode.window.showWarningMessage("Gerar " + kind.label + " em " + vscode.workspace.asRelativePath(uri) + "?", { modal: true }, "Gerar");
  if (confirm !== "Gerar") return;
  await vscode.window.withProgress({ location: vscode.ProgressLocation.Notification, title: "Gerando Scaffold .NET...", cancellable: false }, async () => {
    try { output.appendLine(await runDotnet(args, folder)); output.show(true); await vscode.commands.executeCommand("workbench.files.action.refreshFilesExplorer"); void vscode.window.showInformationMessage("Scaffold gerado com sucesso."); }
    catch (error) { const detail = error instanceof Error ? error.message : String(error); output.appendLine(detail); output.show(true); void vscode.window.showErrorMessage("Falha ao gerar Scaffold. Verifique as dependências, o Model e o DbContext: " + detail); }
  });
}

async function openDotnetScaffold(): Promise<void> {
  const action = await vscode.window.showQuickPick([
    { label: "Gerar Scaffold", description: "Controller MVC, CRUD + Views, API, Razor Pages, Identity e Areas", value: "generate" },
    { label: "Instalar dependências", description: "Instalar o gerador e o pacote da mesma versão principal do .NET 10/11", value: "install" },
    { label: "Pesquisar / diagnosticar", description: "Detectar framework, SDK, gerador e dependências compatíveis", value: "search" }
  ], { title: "Vibe Studio — Scaffold .NET 10 / .NET 11" });
  if (action?.value === "search") await searchDotnetScaffold();
  else if (action?.value === "install") await installDotnetScaffold();
  else if (action?.value === "generate") await createDotnetScaffold();
}



function shellQuote(value: string): string {
  return "'" + value.replace(/'/g, "'\\''") + "'";
}

async function startDotnetProject(): Promise<void> {
  const uri = await getScaffoldProject();
  if (!uri) return;
  const folder = vscode.workspace.getWorkspaceFolder(uri)?.uri.fsPath;
  if (!folder) return;
  const terminal = vscode.window.createTerminal({ name: "Vibe Studio — dotnet run", cwd: folder });
  terminal.show(true);
  terminal.sendText("dotnet run --project " + shellQuote(uri.fsPath));
}

async function manageNugetPackages(): Promise<void> {
  const uri = await getScaffoldProject();
  if (!uri) return;
  const folder = vscode.workspace.getWorkspaceFolder(uri)?.uri.fsPath;
  if (!folder) return;
  const action = await vscode.window.showQuickPick([
    { label: "Instalar pacote NuGet", description: "dotnet add package", value: "add" },
    { label: "Remover pacote NuGet", description: "dotnet remove package", value: "remove" },
    { label: "Listar pacotes instalados", description: "Exibir dependências diretas e transitivas", value: "list" },
    { label: "Atualizar pacote", description: "Adicionar a versão mais recente compatível", value: "update" },
    { label: "Pesquisar no NuGet.org", description: "Abrir catálogo oficial de pacotes", value: "search" }
  ], { title: "Gerenciador de pacotes NuGet", placeHolder: "Selecione uma operação" });
  if (!action) return;
  if (action.value === "list") {
    try {
      output.appendLine(await runDotnet(["list", uri.fsPath, "package"], folder));
      output.show(true);
    } catch (error) {
      void vscode.window.showErrorMessage("Falha ao listar pacotes: " + (error instanceof Error ? error.message : String(error)));
    }
    return;
  }
  if (action.value === "search") {
    const query = await vscode.window.showInputBox({ title: "Pesquisar pacote NuGet", prompt: "Informe o nome ou assunto do pacote." });
    if (query?.trim()) await vscode.env.openExternal(vscode.Uri.parse("https://www.nuget.org/packages?q=" + encodeURIComponent(query.trim())));
    return;
  }
  const packageId = await vscode.window.showInputBox({
    title: action.value === "remove" ? "Remover pacote NuGet" : "Identificador do pacote NuGet",
    prompt: "Ex.: Microsoft.EntityFrameworkCore.SqlServer",
    validateInput: value => /^[A-Za-z0-9][A-Za-z0-9._-]*$/.test(value.trim()) ? undefined : "Informe um Package ID válido."
  });
  if (!packageId?.trim()) return;
  const args = action.value === "remove"
    ? ["remove", uri.fsPath, "package", packageId.trim()]
    : ["add", uri.fsPath, "package", packageId.trim()];
  await vscode.window.withProgress({ location: vscode.ProgressLocation.Notification, title: "Executando operação NuGet...", cancellable: false }, async () => {
    try {
      output.appendLine(await runDotnet(args, folder));
      output.show(true);
      void vscode.window.showInformationMessage("Operação NuGet concluída.");
    } catch (error) {
      const detail = error instanceof Error ? error.message : String(error);
      output.appendLine(detail); output.show(true);
      void vscode.window.showErrorMessage("Falha na operação NuGet: " + detail);
    }
  });
}


async function ensureEfCoreTools(uri: vscode.Uri, folder: string): Promise<void> {
  const source = Buffer.from(await vscode.workspace.fs.readFile(uri)).toString("utf8");
  const tfm = source.match(/<TargetFrameworks?>([^<]+)<\/TargetFrameworks?>/i)?.[1]?.trim() ?? "";
  const major = Number(tfm.match(/net(\d+)/i)?.[1] ?? 0);
  if (![10, 11].includes(major)) {
    throw new Error("A automação do Entity Framework está preparada para projetos .NET 10 e .NET 11. Framework detectado: " + (tfm || "não identificado"));
  }
  const tools = await runDotnet(["tool", "list", "--global"]).catch(() => "");
  const toolArgs = /dotnet-ef/i.test(tools)
    ? ["tool", "update", "--global", "dotnet-ef", "--version", major + ".*"]
    : ["tool", "install", "--global", "dotnet-ef", "--version", major + ".*"];
  await runDotnet(toolArgs, folder);
  if (!/Microsoft\.EntityFrameworkCore\.Design/i.test(source)) {
    await runDotnet(["add", uri.fsPath, "package", "Microsoft.EntityFrameworkCore.Design", "--version", major + ".*"], folder);
  }
}

async function manageEntityFramework(): Promise<void> {
  const uri = await getScaffoldProject();
  if (!uri) return;
  const folder = vscode.workspace.getWorkspaceFolder(uri)?.uri.fsPath;
  if (!folder) return;
  const action = await vscode.window.showQuickPick([
    { label: "Adicionar migration", description: "dotnet ef migrations add", value: "add" },
    { label: "Aplicar migrations / atualizar banco", description: "dotnet ef database update", value: "update" },
    { label: "Remover última migration", description: "dotnet ef migrations remove", value: "remove" },
    { label: "Listar migrations", description: "dotnet ef migrations list", value: "list" },
    { label: "Instalar ferramenta dotnet-ef", description: "Ferramenta global do Entity Framework Core", value: "install" },
    { label: "Pesquisar Scaffold de banco de dados", description: "Gerar entidades e DbContext a partir de um banco existente", value: "reverse" }
  ], { title: "Entity Framework Core", placeHolder: "Selecione uma operação" });
  if (!action) return;
  if (action.value !== "install") {
    try { await ensureEfCoreTools(uri, folder); }
    catch (error) { void vscode.window.showErrorMessage("Não foi possível preparar as ferramentas do Entity Framework: " + (error instanceof Error ? error.message : String(error))); return; }
  }
  let args: string[] = [];
  if (action.value === "add") {
    const name = await vscode.window.showInputBox({ title: "Nome da migration", value: "InitialCreate", validateInput: value => /^[A-Za-z_][A-Za-z0-9_]*$/.test(value) ? undefined : "Use letras, números e _." });
    if (!name) return;
    args = ["ef", "migrations", "add", name];
  } else if (action.value === "update") args = ["ef", "database", "update"];
  else if (action.value === "remove") args = ["ef", "migrations", "remove"];
  else if (action.value === "list") args = ["ef", "migrations", "list"];
  else if (action.value === "install") args = ["tool", "install", "--global", "dotnet-ef"];
  else {
    const provider = await vscode.window.showQuickPick([
      { label: "SQL Server", value: "Microsoft.EntityFrameworkCore.SqlServer" },
      { label: "SQLite", value: "Microsoft.EntityFrameworkCore.Sqlite" },
      { label: "PostgreSQL", value: "Npgsql.EntityFrameworkCore.PostgreSQL" },
      { label: "MySQL / MariaDB (Pomelo)", value: "Pomelo.EntityFrameworkCore.MySql" }
    ], { title: "Provedor do banco de dados" });
    if (!provider) return;
    const connection = await vscode.window.showInputBox({ title: "String de conexão", prompt: "A string será usada somente neste comando; evite salvar credenciais em arquivos compartilhados.", password: true, ignoreFocusOut: true });
    if (!connection) return;
    const outputDir = await vscode.window.showInputBox({ title: "Pasta para entidades", value: "Models" });
    if (outputDir === undefined || outputDir.startsWith("/") || outputDir.split(/[\\/]/).includes("..")) return;
    const contextName = await vscode.window.showInputBox({ title: "Nome do DbContext", value: "AppDbContext", validateInput: value => /^[A-Za-z_][A-Za-z0-9_]*$/.test(value) ? undefined : "Nome inválido." });
    if (!contextName) return;
    const providerPackage = provider.value;
    const confirm = await vscode.window.showWarningMessage("Instalar o provedor " + providerPackage + " e gerar entidades/DbContext em " + outputDir + "?", { modal: true }, "Continuar");
    if (confirm !== "Continuar") return;
    try {
      await runDotnet(["add", uri.fsPath, "package", providerPackage], folder);
      const providerName = provider.value === "Microsoft.EntityFrameworkCore.SqlServer" ? "Microsoft.EntityFrameworkCore.SqlServer"
        : provider.value === "Microsoft.EntityFrameworkCore.Sqlite" ? "Microsoft.EntityFrameworkCore.Sqlite"
          : provider.value === "Npgsql.EntityFrameworkCore.PostgreSQL" ? "Npgsql.EntityFrameworkCore.PostgreSQL" : "Pomelo.EntityFrameworkCore.MySql";
      const efArgs = ["ef", "dbcontext", "scaffold", connection, providerName, "--output-dir", outputDir, "--context", contextName, "--force"];
      output.appendLine(await runDotnet(efArgs, folder)); output.show(true);
      void vscode.window.showInformationMessage("Scaffold do banco concluído.");
    } catch (error) {
      const detail = error instanceof Error ? error.message : String(error);
      output.appendLine(detail); output.show(true);
      void vscode.window.showErrorMessage("Falha no Scaffold do banco: " + detail);
    }
    return;
  }
  try {
    output.appendLine(await runDotnet(args, folder));
    output.show(true);
    void vscode.window.showInformationMessage("Operação do Entity Framework Core concluída.");
  } catch (error) {
    const detail = error instanceof Error ? error.message : String(error);
    output.appendLine(detail); output.show(true);
    void vscode.window.showErrorMessage("Falha no Entity Framework Core: " + detail);
  }
}

async function createDotnetArtifact(resource?: vscode.Uri): Promise<void> {
  const root = (resource ? vscode.workspace.getWorkspaceFolder(resource) : undefined) ?? vscode.workspace.workspaceFolders?.[0];
  if (!root) { void vscode.window.showWarningMessage("Abra uma pasta de projeto antes de criar um componente."); return; }
  const kind = await vscode.window.showQuickPick([
    { label: "Model C#", value: "class", folder: "Models", description: "Classe de domínio / modelo" },
    { label: "Entity C#", value: "class", folder: "Entities", description: "Entidade persistida pelo Entity Framework" },
    { label: "DTO C#", value: "class", folder: "DTOs", description: "Objeto de transferência de dados" },
    { label: "ViewModel C#", value: "class", folder: "ViewModels", description: "Modelo específico para apresentação" },
    { label: "DbContext C#", value: "context", folder: "Data", description: "Classe base para acesso a dados EF Core" },
    { label: "Classe C#", value: "class", folder: "Classes", description: "Nova classe C#" },
    { label: "Interface C#", value: "interface", folder: "Interfaces", description: "Contrato de implementação" },
    { label: "Enum C#", value: "enum", folder: "Enums", description: "Tipo enumerado" },
    { label: "Record C#", value: "record", folder: "Models", description: "Tipo imutável para dados" },
    { label: "Struct C#", value: "struct", folder: "Models", description: "Tipo por valor" },
    { label: "Razor View (.cshtml)", value: "view", folder: "Views", description: "Criar uma view Razor" },
    { label: "Razor Partial View", value: "view", folder: "Views/Shared", description: "Criar uma view parcial" },
    { label: "_ViewImports.cshtml", value: "viewimports", folder: "Views", description: "Imports e Tag Helpers globais para Views" },
    { label: "_ViewStart.cshtml", value: "viewstart", folder: "Views", description: "Layout padrão para Views" }
  ], { title: "Novo item C# / .NET" });
  if (!kind) return;
  const name = await vscode.window.showInputBox({ title: "Nome do arquivo ou classe", value: kind.value === "view" ? "Index" : kind.value === "viewimports" ? "_ViewImports" : kind.value === "viewstart" ? "_ViewStart" : "Produto", validateInput: value => /^[A-Za-z_][A-Za-z0-9_]*$/.test(value) ? undefined : "Use letras, números e _; comece com letra ou _." });
  if (!name) return;
  let contextFolder = "";
  if (resource && root) {
    try {
      const stat = await vscode.workspace.fs.stat(resource);
      if (stat.type & vscode.FileType.Directory) {
        contextFolder = path.relative(root.uri.fsPath, resource.fsPath).split(path.sep).join("/");
      }
    } catch {
      contextFolder = "";
    }
  }
  const defaultFolder = contextFolder || kind.folder;
  const folder = await vscode.window.showInputBox({ title: "Pasta relativa ao projeto", value: defaultFolder, validateInput: value => value.startsWith("/") || value.split(/[\\/]/).includes("..") ? "A pasta deve ficar dentro do projeto." : undefined });
  if (folder === undefined) return;
  const namespace = await vscode.window.showInputBox({ title: "Namespace C#", value: (root.name + "." + folder.replace(/[\\/]/g, ".")).replace(/[^A-Za-z0-9_.]/g, "_"), validateInput: value => /^[A-Za-z_][A-Za-z0-9_.]*$/.test(value) ? undefined : "Namespace inválido." });
  if (namespace === undefined) return;
  const extension = ["view", "viewimports", "viewstart"].includes(kind.value) ? ".cshtml" : ".cs";
  const target = vscode.Uri.joinPath(root.uri, folder, name + extension);
  try {
    await vscode.workspace.fs.stat(target);
    void vscode.window.showWarningMessage("O arquivo já existe; nenhum conteúdo foi sobrescrito.");
    return;
  } catch (error) {
    if ((error as vscode.FileSystemError).code !== "FileNotFound") throw error;
  }
  let generatedProperties = "";
  if (["class", "interface", "enum", "record", "struct"].includes(kind.value)) {
    const fields = await vscode.window.showInputBox({
      title: "Propriedades do componente",
      prompt: "Opcional. Informe Nome:tipo separados por vírgula. Tipos: string, int, decimal, bool, DateTime, Guid, double, long.",
      value: "Nome:string, Ativo:bool",
      validateInput: value => {
        const allowedTypes = new Set(["string", "int", "decimal", "bool", "DateTime", "Guid", "double", "long"]);
        const invalid = value.split(",").map(item => item.trim()).filter(Boolean).find(item => {
          const match = item.match(/^([A-Za-z_][A-Za-z0-9_]*):([A-Za-z]+)$/);
          return !match || !allowedTypes.has(match[2]);
        });
        return invalid ? "Propriedade inválida: " + invalid + ". Use Nome:string, Preco:decimal, Ativo:bool." : undefined;
      }
    });
    if (fields === undefined) return;
    const allowedTypes = new Set(["string", "int", "decimal", "bool", "DateTime", "Guid", "double", "long"]);
    const parsed = fields.split(",").map(item => item.trim()).filter(Boolean).map(item => {
      const match = item.match(/^([A-Za-z_][A-Za-z0-9_]*):([A-Za-z]+)$/);
      if (!match || !allowedTypes.has(match[2])) throw new Error("Propriedade inválida: " + item);
      return "    public " + match[2] + " " + match[1] + " { get; set; }";
    });
    generatedProperties = parsed.join("\n");
  }
  let content: string;
  if (kind.value === "viewimports") {
    content = "@using " + namespace + "\n@addTagHelper *, Microsoft.AspNetCore.Mvc.TagHelpers\n";
  } else if (kind.value === "viewstart") {
    content = "@{\n    Layout = \"_Layout\";\n}\n";
  } else if (kind.value === "view") {
    content = "@model dynamic\n@{\n    ViewData[\"Title\"] = \"" + name + "\";\n}\n\n<h1>@ViewData[\"Title\"]</h1>\n";
  } else if (kind.value === "context") {
    content = "using Microsoft.EntityFrameworkCore;\n\nnamespace " + namespace + ";\n\npublic class " + name + " : DbContext\n{\n    public " + name + "(DbContextOptions<" + name + "> options) : base(options) { }\n}\n";
  } else {
    const declaration = kind.value === "interface" ? "public interface " + name + "\n{\n}\n"
      : kind.value === "enum" ? "public enum " + name + "\n{\n    Default\n}\n"
        : kind.value === "record" ? "public record " + name + "(int Id);\n"
          : kind.value === "struct" ? "public struct " + name + "\n{\n    public int Id { get; set; }\n}\n"
            : "public class " + name + "\n{\n    public int Id { get; set; }" + (generatedProperties ? "\n" + generatedProperties : "") + "\n}\n";
    content = "namespace " + namespace + ";\n\n" + declaration;
  }
  await vscode.workspace.fs.createDirectory(vscode.Uri.joinPath(root.uri, folder));
  await vscode.workspace.fs.writeFile(target, Buffer.from(content, "utf8"));
  const document = await vscode.workspace.openTextDocument(target);
  await vscode.window.showTextDocument(document);
  void vscode.window.showInformationMessage(["view", "viewimports", "viewstart"].includes(kind.value) ? "Arquivo Razor criado." : "Componente C# criado.");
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
:root{color-scheme:dark;--bg:#1f1f1f;--panel:#252526;--panel2:#2d2d30;--line:#3f3f46;--text:#f1f1f1;--muted:#a6a6a6;--accent:#4c9aff}
*{box-sizing:border-box}body{margin:0;background:radial-gradient(ellipse at 18% 0%,#26394d 0%,var(--bg) 48%);color:var(--text);font:14px Inter,Segoe UI,Arial,sans-serif}
main{max-width:1050px;margin:0 auto;padding:48px 42px 56px}
header{display:flex;align-items:center;gap:18px;margin-bottom:44px}
.logo{width:64px;height:64px;border-radius:18px;box-shadow:0 12px 36px #0006}
h1{font-size:32px;letter-spacing:-.8px;margin:0 0 6px;font-weight:650}
.subtitle{color:var(--muted);font-size:14px}
.section{font-size:12px;text-transform:uppercase;letter-spacing:1.5px;color:var(--muted);margin:30px 0 14px}
.grid{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:14px}
.card{background:linear-gradient(145deg,var(--panel2),var(--panel));border:1px solid var(--line);border-radius:12px;padding:19px;text-align:left;color:var(--text);min-height:128px;cursor:pointer;transition:border-color .15s,transform .15s}
.card:hover{border-color:var(--accent);transform:translateY(-2px)}
.card .icon{display:inline-flex;width:34px;height:34px;align-items:center;justify-content:center;border-radius:9px;background:#0e639c33;color:#75beff;font-size:18px;margin-bottom:13px}
.card strong{display:block;font-size:14px;margin-bottom:6px}
.card span:last-child{display:block;color:var(--muted);font-size:12px;line-height:1.45}
.secondary{display:flex;gap:10px;flex-wrap:wrap}
.secondary button{border:1px solid var(--line);border-radius:8px;padding:10px 13px;background:#252526;color:var(--text);cursor:pointer}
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
<button class="card" data-command="vibeStudio.openDotnetScaffold"><span class="icon">⌘</span><strong>Scaffold C# / .NET</strong><span>Pesquise dependências e gere Controllers, APIs, Razor Pages e Identity.</span></button>
<button class="card" data-command="vibeStudio.findCsharpTools"><span class="icon">C#</span><strong>Ferramentas C# e .NET</strong><span>Instale suporte de linguagem, Solution Explorer, NuGet e depuração.</span></button>
<button class="card" data-command="vibeStudio.createDotnetArtifact"><span class="icon">{} </span><strong>Model, Entity, DTO e View</strong><span>Crie classes C#, DbContext e Razor Views.</span></button>
<button class="card" data-command="vibeStudio.startDotnetProject"><span class="icon">▶</span><strong>Iniciar projeto</strong><span>Execute o projeto selecionado com dotnet run.</span></button>
<button class="card" data-command="vibeStudio.manageNuget"><span class="icon">📦</span><strong>Pacotes NuGet</strong><span>Instale, remova, atualize e liste dependências.</span></button>
<button class="card" data-command="vibeStudio.entityFramework"><span class="icon">▤</span><strong>Entity Framework Core</strong><span>Migrations, banco de dados e Scaffold reverso.</span></button>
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
    "vibeStudio.openDotnetScaffold",
    "vibeStudio.checkDotnet",
    "vibeStudio.openDotnetDownloads",
    "vibeStudio.installPortuguesePack",
    "vibeStudio.configureAi",
    "vibeStudio.createDotnetArtifact",
    "vibeStudio.startDotnetProject",
    "vibeStudio.manageNuget",
    "vibeStudio.entityFramework",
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

type SolutionExplorerNodeKind = "workspace" | "solutions" | "projects" | "solution" | "project";

class SolutionExplorerNode extends vscode.TreeItem {
  constructor(
    label: string,
    readonly kind: SolutionExplorerNodeKind,
    readonly uri?: vscode.Uri
  ) {
    const expandable = kind === "workspace" || kind === "solutions" || kind === "projects";
    super(label, expandable ? vscode.TreeItemCollapsibleState.Collapsed : vscode.TreeItemCollapsibleState.None);
    this.contextValue = kind;
    this.iconPath = new vscode.ThemeIcon(
      kind === "workspace" ? "root-folder"
        : kind === "solutions" ? "file-text"
          : kind === "projects" ? "project"
            : kind === "solution" ? "file-text"
              : "symbol-class"
    );
    if (uri && (kind === "solution" || kind === "project")) {
      this.resourceUri = uri;
      this.description = vscode.workspace.asRelativePath(uri, false);
      this.command = { command: "vscode.open", title: "Abrir", arguments: [uri] };
    }
  }
}

class SolutionExplorerProvider implements vscode.TreeDataProvider<SolutionExplorerNode> {
  private readonly changeEmitter = new vscode.EventEmitter<SolutionExplorerNode | undefined | null | void>();
  readonly onDidChangeTreeData = this.changeEmitter.event;

  refresh(): void {
    this.changeEmitter.fire();
  }

  getTreeItem(element: SolutionExplorerNode): vscode.TreeItem {
    return element;
  }

  async getChildren(element?: SolutionExplorerNode): Promise<SolutionExplorerNode[]> {
    if (!element) {
      return (vscode.workspace.workspaceFolders ?? []).map(folder =>
        new SolutionExplorerNode(folder.name, "workspace", folder.uri)
      );
    }

    if (element.kind === "workspace" && element.uri) {
      return [
        new SolutionExplorerNode("Soluções", "solutions", element.uri),
        new SolutionExplorerNode("Projetos", "projects", element.uri)
      ];
    }

    if (!element.uri || (element.kind !== "solutions" && element.kind !== "projects")) {
      return [];
    }

    const patterns = element.kind === "solutions"
      ? ["**/*.sln", "**/*.slnx"]
      : ["**/*.csproj", "**/*.fsproj", "**/*.vbproj"];
    const matches = await Promise.all(patterns.map(pattern =>
      vscode.workspace.findFiles(
        new vscode.RelativePattern(element.uri!, pattern),
        "**/{bin,obj,node_modules}/**",
        200
      )
    ));
    return matches.flat()
      .sort((left, right) => left.fsPath.localeCompare(right.fsPath))
      .map(uri => new SolutionExplorerNode(
        path.basename(uri.fsPath),
        element.kind === "solutions" ? "solution" : "project",
        uri
      ));
  }

  dispose(): void {
    this.changeEmitter.dispose();
  }
}

export function activate(context: vscode.ExtensionContext): void {
  extensionContext = context;
  const solutionExplorer = new SolutionExplorerProvider();
  context.subscriptions.push(
    solutionExplorer,
    vscode.window.registerTreeDataProvider("vibeStudio.solutionExplorer", solutionExplorer),
    vscode.commands.registerCommand("vibeStudio.refreshSolutionExplorer", () => solutionExplorer.refresh()),
    vscode.workspace.onDidChangeWorkspaceFolders(() => solutionExplorer.refresh()),
    output,
    vscode.commands.registerCommand("vibeStudio.createDotnetProject", createDotnetProject),
    vscode.commands.registerCommand("vibeStudio.checkDotnet", checkDotnet),
    vscode.commands.registerCommand("vibeStudio.cloneRepository", cloneRepository),
    vscode.commands.registerCommand("vibeStudio.dotnetTask", runDotnetTask),
    vscode.commands.registerCommand("vibeStudio.openDotnetDownloads", openDotnetDownloads),
    vscode.commands.registerCommand("vibeStudio.configureAi", configureAi),
    vscode.commands.registerCommand("vibeStudio.askAi", askAi),
    vscode.commands.registerCommand("vibeStudio.findCsharpTools", findCsharpTools),
    vscode.commands.registerCommand("vibeStudio.openDotnetScaffold", openDotnetScaffold),
    vscode.commands.registerCommand("vibeStudio.installPortuguesePack", installPortuguesePack),
    vscode.commands.registerCommand("vibeStudio.openWelcomePage", openWelcomePage),
    vscode.commands.registerCommand("vibeStudio.startDotnetProject", startDotnetProject),
    vscode.commands.registerCommand("vibeStudio.manageNuget", manageNugetPackages),
    vscode.commands.registerCommand("vibeStudio.entityFramework", manageEntityFramework),
    vscode.commands.registerCommand("vibeStudio.createDotnetArtifact", createDotnetArtifact),
    vscode.commands.registerCommand("vibeStudio.createDotnetArea", createDotnetArea),
    vscode.commands.registerCommand("vibeStudio.openProjectTerminal", openProjectTerminal)
  );
  if (!vscode.workspace.workspaceFolders?.length) {
    openWelcomePage();
  }
}

export function deactivate(): void {
  welcomePanel?.dispose();
  output.dispose();
}
