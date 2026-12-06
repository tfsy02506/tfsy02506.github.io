<#
tfshiyi 交互客户端 PowerShell版本
对齐原python脚本逻辑
#>

$baseUri = "https://tfshiyi.cn/api"
$urlLogin      = "$baseUri/auth/login"
$urlRegister   = "$baseUri/auth/register"
$urlPosts      = "$baseUri/posts"
$urlSnapshot   = "$baseUri/snapshot"

# 全局状态
$global:cookies = New-Object System.Net.CookieContainer
$global:alllist = @{
    ways=@('lg','post','ments')
    data=@(@{name=""},@{password=""})
    comments=@{}
    posts=@{}
}
$global:all  = @()       # cd路径栈
$global:all_ = ""        # 路径字符串如 comments>
$global:oaa  = ""

$headers = @{
    "User-Agent" = "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/154.0.0.0 Safari/537.36 Edg/154.0.0.0"
}

function Invoke-Login {
    param([string]$line)
    $parts = $line -split '\s+',2
    $name = $parts[0]
    $pass = $parts[1]
    $body = @{username=$name; password=$pass}
    try{
        $resp = Invoke-WebRequest -Uri $urlLogin -Method Post -Body $body -Headers $headers -SessionVariable webSession
        $global:cookies = $webSession.Cookies
        $global:alllist.data[0].name = $name
        Write-Output $resp.StatusCode
    }catch{
        Write-Warning "登录失败 $_"
    }
}

function Invoke-EPost {
    param([string]$line)
    $parts = $line -split '\s+',2
    $tit = $parts[0]
    $com = $parts[1]
    $body = @{
        boardId="1"
        content=$com
        images=@()
        tags=@()
        title=$tit
    }
    try{
        Invoke-WebRequest -Uri $urlPosts -Method Post -Body $body -Headers $headers -WebSession $global:cookies
    }catch{
        Write-Warning "发帖失败 $_"
    }
}

function Set-CdPath {
    param([string]$ways)
    $global:oaa = $global:all_
    $global:all += $ways
    $helper = $global:alllist
    foreach($p in $global:all){
        $helper = $helper[$p]
    }
    $global:all_ = $global:all_ + "$ways>"
    try{
        return $helper.Keys
    }catch{
        return $helper
    }
}

function Invoke-RePost {
    param([string]$line)
    $helper = $global:alllist
    foreach($p in $global:all){
        $helper = $helper[$p]
    }
    $postId = $helper.id
    $uri = "$baseUri/posts/$postId/comments"
    $body = @{content=$line; parentId=$null}
    try{
        Invoke-WebRequest -Uri $uri -Method Post -Body $body -Headers $headers -WebSession $global:cookies
    }catch{
        Write-Warning "评论失败 $_"
    }
}

function Get-Lis {
    $helper = $global:alllist
    foreach($p in $global:all){
        $helper = $helper[$p]
    }
    try{
        return $helper.Keys
    }catch{
        return $helper
    }
}

function Get-Lisi {
    param([string]$line)
    $parts = $line -split '\s+',2
    $k1=$parts[0]; $k2=$parts[1]
    $keyp=@()
    try{
        $helper = $global:alllist
        foreach($p in $global:all){
            $helper = $helper[$p]
        }
        foreach($k in $helper.Keys){
            if($helper[$k][$k1] -eq $k2){
                $keyp += $k
            }
        }
        return $keyp
    }catch{
        return "fuck"
    }
}

function Invoke-Like {
    $helper = $global:alllist
    foreach($p in $global:all){
        $helper = $helper[$p]
    }
    $pid = $helper.id
    $uri = "$baseUri/posts/$pid/like"
    try{
        $r = Invoke-WebRequest -Uri $uri -Method Post -Body @{} -Headers $headers -WebSession $global:cookies
        Write-Output $r.StatusCode
    }catch{
        Write-Warning "点赞失败 $_"
    }
}

function Invoke-Update {
    try{
        $resp = Invoke-WebRequest -Uri $urlSnapshot -Method Get -Headers $headers -WebSession $global:cookies
        $j = $resp.Content | ConvertFrom-Json
        $postsSnapshot  = $j.data.snapshot.posts
        $commentsSnapshot = $j.data.snapshot.comments

        $global:alllist.comments = @{}
        $global:alllist.posts = @{}

        foreach($i in $postsSnapshot){
            $global:alllist.comments[$i.title] = @{
                theme = $i.content
                authou = $i.authorId
                id = $i.id
                like = $i.likes
            }
        }
        foreach($i in $commentsSnapshot){
            $global:alllist.posts[$i.id] = @{
                theme = $i.content
                postid = $i.postId
            }
        }
        Write-Host "update完成，已拉取快照"
    }catch{
        Write-Warning "update拉取快照失败 $_"
    }
}

# 主交互循环
while($true){
    try{
        $prompt = "epost>$global:all_"
        $ins = Read-Host $prompt
        if([string]::IsNullOrWhiteSpace($ins)){continue}
        $cmd,$rest = $ins -split '\s+',2

        switch($cmd){
            "cd" {
                $res = Set-CdPath -ways $rest
                Write-Output $res
            }
            "back"{
                if($global:all.Count -gt 0){ $global:all = $global:all[0..($global:all.Count-2)] }
                $tall=""
                foreach($a in $global:all){ $tall += "$a>" }
                $global:all_ = $tall
            }
            "lg" { Invoke-Login -line $rest }
            "update" { Invoke-Update }
            "posts" { Invoke-EPost -line $rest }
            "repost" { Invoke-RePost -line $rest }
            "like" { Invoke-Like }
            "lis" { Get-Lis | Write-Output }
            "lisi" { Get-Lisi -line $rest | Write-Output }
            default { Write-Host "命令: lg cd back update posts repost like lis lisi" }
        }
    }catch{
        # 吞异常，和原python行为对齐
    }
}
