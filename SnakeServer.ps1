$Port = 7777
$Width = 180
$Height = 240
$TickRate = 30

Add-Type -AssemblyName System.Net
Add-Type -AssemblyName System.Text.Json

$players = @{}
$food = @()

function New-Food {
    @{
        x = Get-Random -Minimum 0 -Maximum $Width
        y = Get-Random -Minimum 0 -Maximum $Height
    }
}

for($i=0;$i -lt 100;$i++){
    $food += New-Food
}

$listener = [System.Net.Sockets.TcpListener]::new(
    [System.Net.IPAddress]::Any,
    $Port
)

$listener.Start()

Write-Host "PS1 Snake Server"
Write-Host "Port: $Port"
Write-Host "World: ${Width}x${Height}"
Write-Host "Running..."

$clients = @{}

function Send-State {
    $state = @{
        players = @($players.Values)
        food = $food
    }

    $json = $state | ConvertTo-Json -Compress

    foreach($c in $clients.Values){
        try{
            $bytes = [Text.Encoding]::UTF8.GetBytes($json+"`n")
            $c.Write($bytes,0,$bytes.Length)
        }
        catch{}
    }
}


while($true){

    while($listener.Pending()){

        $client = $listener.AcceptTcpClient()

        $id = [guid]::NewGuid().ToString()

        $players[$id] = @{
            id=$id
            name="Player"
            alive=$true
            score=0
            dir="E"
            snake=@(
                @{
                    x=90
                    y=120
                }
            )
        }

        $clients[$id]=$client

        Write-Host "Player connected: $id"
    }


    foreach($id in @($players.Keys)){

        $p=$players[$id]

        if(!$p.alive){continue}

        $head=$p.snake[0]

        switch($p.dir){

            "N" {$head.y--}
            "S" {$head.y++}
            "W" {$head.x--}
            "E" {$head.x++}

        }

        $p.snake = @($head)+$p.snake

        $p.snake=$p.snake[0..([Math]::Min($p.snake.Count-1,10))]


        if(
            $head.x -lt 0 -or
            $head.y -lt 0 -or
            $head.x -ge $Width -or
            $head.y -ge $Height
        ){
            $p.alive=$false
        }


        foreach($f in @($food)){

            if(
                $head.x -eq $f.x -and
                $head.y -eq $f.y
            ){
                $p.score+=100
                $food.Remove($f)
                $food += New-Food
            }
        }


    }


    Send-State

    Start-Sleep -Milliseconds ([Math]::Floor(1000/$TickRate))
}
