#requires -Version 5.1
[CmdletBinding()]
param(
    [ValidateSet('Verify','Quiet','Sound','Restore')]
    [string]$Mode = 'Verify'
)

$ErrorActionPreference = 'Stop'
$folder = Join-Path $PSScriptRoot '下载'
$packages = [ordered]@{
    Quiet   = @('安装无声版','b45cd468568bfbecbd933fa41d2ce284211c60dfe0c234e1434c1b324163ff57')
    Sound   = @('安装有声版','23b11268681660c539068236f197c1ae570da0a74b5c3562c9ee5015cd0f135d')
    Restore = @('还原','b824d9bf7164c92308ec7ea01d260b688d25f93e6d13307a840ef15da8e04ec9')
}
if ($Mode -eq 'Verify') { $selected = $packages.Keys } else { $selected = @($Mode) }
foreach ($key in $selected) {
    $label, $expected = $packages[$key]
    $path = Join-Path $folder "笔画接力 1.6 - $label.exe"
    $stream = [IO.File]::Open($path,'Open','Read','Read')
    try {
        $actual = (Get-FileHash -InputStream $stream -Algorithm SHA256).Hash
        if ($actual -ne $expected) { throw "SHA-256 校验失败：$label。请从仓库的同一版本重新下载。" }
        if ($Mode -eq 'Verify') { Write-Output "校验通过：$label"; continue }
        $proc = Start-Process -FilePath $path -ArgumentList '--unattended' -Wait -PassThru
        $code = $proc.ExitCode
        $proc.Dispose()
        switch ($code) {
            0 { Write-Output "操作完成：$label" }
            1 { Write-Error '未能完成。请检查官方客户端注册、快捷方式冲突和目录权限。手动打开同一 EXE 可查看具体提示。' -ErrorAction Continue }
            3 { Write-Error '请保存工作并从托盘或菜单完全退出目标客户端，再执行还原。使用该客户端的 agent 应转交独立 PowerShell 或手动还原。' -ErrorAction Continue }
            4 { Write-Error '另一个安装或还原程序正在运行，请稍后重试。' -ErrorAction Continue }
            5 { Write-Error '桌面入口已恢复，部分文件被占用。等动画结束后再次还原。' -ErrorAction Continue }
            default { Write-Error "安装工具退出码 $code。请保留安装目录中的原快捷方式备份。" -ErrorAction Continue }
        }
        exit $code
    } finally { $stream.Dispose() }
}
exit 0
