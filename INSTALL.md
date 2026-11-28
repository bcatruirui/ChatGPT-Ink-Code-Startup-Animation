# 用 Codex 安装或还原「ChatGPT笔画Code启动动画」

请在希望使用动画的 Windows 电脑、目标用户的桌面会话中执行。需要 Windows PowerShell 5.1 和从开始菜单能打开的商店版 Codex 或 ChatGPT。常规安装使用当前用户权限。Windows 10 22H2 x64 已测试，Windows 11 待实测。

## 1. 检查目标客户端

在 Windows PowerShell 中列出本用户注册的受支持入口。结果为空时，先请用户安装并打开官方桌面客户端。无需登录信息、API Key 或聊天记录。

```powershell
Get-StartApps | Where-Object {
    $_.AppID -match '^OpenAI\.(Codex|ChatGPT-Desktop)_2p2nqsd0c76g0![A-Za-z0-9.\-]+$'
} | Select-Object Name, AppID
```

## 2. 获取同一版本的文件

根据用户给出的仓库地址，将仓库克隆到用户允许的工作目录，或使用仓库页面 **Code → Download ZIP**，解压后进入含 `install.ps1` 的目录。保持 `下载` 子目录和文件名完整。agent 可通过 GitHub HTTPS 下载 ZIP 再在本地解压。整包包含三种操作，安装不依赖 Git、Node.js 或 Python。

先阅读 `install.ps1`，再运行校验。下面每行分别启动一个 PowerShell 进程。在自动化中检查每一步的 `$LASTEXITCODE`，校验失败就停止。

```powershell
powershell.exe -NoProfile -NonInteractive -File .\install.ps1 -Mode Verify
```

## 3. 执行用户选择的操作

未指定声音时用 `Quiet`。每次只执行一个操作。例子安装无声版。

```powershell
powershell.exe -NoProfile -NonInteractive -File .\install.ps1 -Mode Quiet
```

| Mode | 行为 |
| --- | --- |
| `Quiet` | 安装或切换到无声版 |
| `Sound` | 安装或切换到有声版 |
| `Restore` | 按本机安装记录还原 |

如果组织策略限制运行 PowerShell 脚本，可按 [SHA-256 清单](下载/SHA256.txt) 校验所选 EXE 后，用下列命令调用同一安装入口。示例为无声版，输出的哈希必须和该文件的清单行一致。系统或安全软件拦截 EXE 时，请将具体提示交给用户。

```powershell
$file = Get-Item -LiteralPath '.\下载\笔画接力 1.6 - 安装无声版.exe'
$hash = (Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash
if ($hash -ne 'b45cd468568bfbecbd933fa41d2ce284211c60dfe0c234e1434c1b324163ff57') {
    throw '安装文件校验失败'
}
$process = Start-Process -FilePath $file.FullName -ArgumentList '--unattended' -PassThru -Wait
$process.ExitCode
```

## 4. 验证结果

退出码 0 表示操作完成。安装后，用下面的只读检查核对指向 `Entry.exe` 的入口、目标应用和声音选项。无声版参数仅含应用 ID，有声版还含 `--sound`。不要为了验证而关闭用户正在使用的客户端。

```powershell
$desktop = [Environment]::GetFolderPath('DesktopDirectory')
$wsh = New-Object -ComObject WScript.Shell
Get-ChildItem -LiteralPath $desktop -Filter '*.lnk' | Where-Object {
    $_.Name -in 'ChatGPT.lnk','Codex.lnk','ChatGPT（笔画接力）.lnk'
} | ForEach-Object {
    $link = $wsh.CreateShortcut($_.FullName)
    if ([IO.Path]::GetFileName($link.TargetPath) -eq 'Entry.exe' -and
        (Test-Path -LiteralPath $link.TargetPath -PathType Leaf)) {
        [pscustomobject]@{ DesktopEntry = $_.Name; Target = $link.TargetPath; Arguments = $link.Arguments }
    }
}
```

首次还原前请保存工作，从托盘或应用菜单完全退出目标客户端。如果当前 Codex 正是被还原的客户端，请让用户退出后从独立的 PowerShell 运行 `powershell.exe -NoProfile -NonInteractive -File .\install.ps1 -Mode Restore`，或双击还原 EXE。还原后，上述检查应不再显示本工具的入口。原快捷方式会逐字节恢复，专为动画创建的快捷方式会移除。

| 退出码 | 处理 |
| --- | --- |
| 1 | 校验或安装出错。查看错误信息，确认客户端、写入权限及桌面冲突。保留原始备份 |
| 2 | 用户取消了手动操作 |
| 3 | 客户端或启动动画仍在运行，退出后重试还原 |
| 4 | 另一项安装或还原正在进行，等该操作结束 |
| 5 | 桌面入口已还原，部分文件仍被占用，稍后再执行还原 |
| 64 | EXE 参数有误，无人值守参数为 `--unattended` |
