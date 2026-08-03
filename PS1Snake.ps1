Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

$ServerIP = "127.0.0.1"
$Port = 7777

$client = New-Object System.Net.Sockets.TcpClient
$client.Connect($ServerIP,$Port)

$stream = $client.GetStream()

$form = New-Object Windows.Forms.Form
$form.Text = "PS1 Snake"
$form.Width = 900
$form.Height = 700
$form.BackColor = "Black"

$canvas = New-Object Windows.Forms.Panel
$canvas.Dock="Fill"
$canvas.BackColor="Black"
$form.Controls.Add($canvas)

$worldW = 180
$worldH = 240

$state = @{
    players=@()
    food=@()
}

$keys=@{}

$form.KeyDown += {
    param($s,$e)
    $keys[$e.KeyCode]=$true
}

$form.KeyUp += {
    param($s,$e)
    $keys[$e.KeyCode]=$false
}

function Send-Move($dir){

    $msg = @{
        type="move"
        dir=$dir
    } | ConvertTo-Json -Compress

    $bytes=[Text.Encoding]::UTF8.GetBytes($msg+"`n")
    $stream.Write($bytes,0,$bytes.Length)
}


$timer = New-Object Windows.Forms.Timer
$timer.Interval=16


$timer.Add_Tick({

    if($keys[[Windows.Forms.Keys]::W] -or $keys[[Windows.Forms.Keys]::Up]){
        Send-Move "N"
    }

    if($keys[[Windows.Forms.Keys]::S] -or $keys[[Windows.Forms.Keys]::Down]){
        Send-Move "S"
    }

    if($keys[[Windows.Forms.Keys]::A] -or $keys[[Windows.Forms.Keys]::Left]){
        Send-Move "W"
    }

    if($keys[[Windows.Forms.Keys]::D] -or $keys[[Windows.Forms.Keys]::Right]){
        Send-Move "E"
    }


    if($stream.DataAvailable){

        $reader = New-Object IO.StreamReader($stream)

        try{
            $line=$reader.ReadLine()

            if($line){
                $state=$line | ConvertFrom-Json
            }

        }catch{}

    }


    $canvas.Invalidate()

})


$canvas.Add_Paint({

    param($sender,$e)

    $g=$e.Graphics

    $g.Clear([Drawing.Color]::FromArgb(10,10,15))


    $scale=3

    foreach($f in $state.food){

        $x=$f.x*$scale
        $y=$f.y*$scale

        $g.DrawString(
            "0",
            [Drawing.Font]::new("Consolas",12),
            [Drawing.Brushes]::White,
            $x,
            $y
        )
    }


    foreach($p in $state.players){

        $pts=New-Object Collections.Generic.List[Drawing.Point]

        foreach($s in $p.snake){

            $pts.Add(
                [Drawing.Point]::new(
                    $s.x*$scale,
                    $s.y*$scale
                )
            )

        }


        if($pts.Count -gt 1){

            $pen=[Drawing.Pen]::new(
                [Drawing.Color]::Lime,
                4
            )

            $g.DrawLines(
                $pen,
                $pts.ToArray()
            )

        }

    }

})


$timer.Start()

[Windows.Forms.Application]::Run($form)
