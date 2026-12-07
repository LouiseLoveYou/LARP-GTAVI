# ==============================================================================
# larp — Graphical Launcher (Modern Dark UI v3 — ASCII Flower Terminal Mode)
# Compatible with larp / larp-amd (options.ini, game-dir.txt, bin\launch.ps1)
# ==============================================================================

param(
    [switch]$ConsoleArt,
    [string]$TargetLaunchScript = "",
    [Parameter(ValueFromRemainingArguments = $true)]
    [string[]]$ForwardArgs
)

function Show-AsciiFlowers {
    $Host.UI.RawUI.WindowTitle = "larp - Lancement"
    Write-Host ""

    $art = @(
        @{ Text = "                        _.-^-._                                  _.-^-._             "; Color = "Magenta" },
        @{ Text = "                      .'  .-.  '.              .-'''-.         .'  .-.  '.           "; Color = "Magenta" },
        @{ Text = "       .-'''-.       /   ( @ )   \           .'  .-.  '.      /   ( * )   \          "; Color = "Magenta" },
        @{ Text = "     .'  .-.  '.    |   .-'-'-.   |         /   ( * )   \    |   .-'-'-.   |         "; Color = "DarkMagenta" },
        @{ Text = "    /   ( * )   \    \   '._.'   /         |   .-'-'-.   |    \   '._.'   /          "; Color = "Magenta" },
        @{ Text = "    |  .-'-'-.  |     '.       .'           \   '._.'   /      '.       .'           "; Color = "DarkMagenta" },
        @{ Text = "     \  '._.'  /        '-._.-'              '.       .'         '-._.-'             "; Color = "Magenta" },
        @{ Text = "      '.     .'            |                   '-._.-'              |                "; Color = "Green" },
        @{ Text = "        '-.-'          .-. | .-.                  |             .-. | .-.            "; Color = "Green" },
        @{ Text = "          |           (   \|/   )             .-. | .-.        (   \|/   )           "; Color = "Green" },
        @{ Text = "      .-. | .-.        '-./|\.-'             (   \|/   )        '-./|\.-'            "; Color = "DarkGreen" },
        @{ Text = "     (   \|/   )           |                  '-./|\.-'             |                "; Color = "Green" },
        @{ Text = "      '-./|\.-'           _|_                     |                _|_               "; Color = "DarkGreen" },
        @{ Text = "   ..---''|''---..____..-'   '-..____..---''''''--|--''''''---..-'   '-..___         "; Color = "DarkGreen" }
    )

    foreach ($row in $art) {
        Write-Host $row.Text -ForegroundColor $row.Color
    }
    Write-Host ""
}

# --- Console Mode: Render ASCII flowers & forward to bin\launch.ps1 ---
if ($ConsoleArt) {
    Show-AsciiFlowers
    if (-not [string]::IsNullOrWhiteSpace($TargetLaunchScript) -and (Test-Path $TargetLaunchScript)) {
        & $TargetLaunchScript @ForwardArgs
    } else {
        Write-Host "[ERREUR] Script introuvable : $TargetLaunchScript" -ForegroundColor Red
        Read-Host "Appuyez sur Entree pour fermer"
    }
    exit $LASTEXITCODE
}

Add-Type -AssemblyName PresentationFramework
Add-Type -AssemblyName PresentationCore
Add-Type -AssemblyName WindowsBase
Add-Type -AssemblyName System.Windows.Forms

# --- Resolve initial folder from script location ---
$ScriptBase = Split-Path -Parent $PSScriptRoot
if (-not (Test-Path (Join-Path $ScriptBase "bin")) -and (Test-Path (Join-Path $PSScriptRoot "options.ini"))) {
    $ScriptBase = $PSScriptRoot
}

# --- Auto-detect real Larp root folder (even if extracted to C:\Games\larp_gui_launcher\) ---
function Find-LarpRoot {
    param([string]$StartDir)

    if (Test-Path (Join-Path $StartDir "bin\launch.ps1")) {
        return $StartDir
    }

    $parent = Split-Path -Parent $StartDir
    if ($parent -and (Test-Path (Join-Path $parent "bin\launch.ps1"))) {
        return $parent
    }

    if ($parent -and (Test-Path $parent)) {
        $siblings = Get-ChildItem -Path $parent -Directory -ErrorAction SilentlyContinue
        foreach ($sib in $siblings) {
            if (Test-Path (Join-Path $sib.FullName "bin\launch.ps1")) {
                return $sib.FullName
            }
        }
    }

    return $StartDir
}

$Script:RootDir = Find-LarpRoot -StartDir $ScriptBase

function Update-LarpPaths {
    $Script:OptionsPath  = Join-Path $Script:RootDir "options.ini"
    $Script:GameDirFile  = Join-Path $Script:RootDir "game-dir.txt"
    $Script:BindingsPath = Join-Path $Script:RootDir "bindings.ini"
    $Script:BuildTxtPath = Join-Path $Script:RootDir "BUILD.txt"
    $Script:LaunchScript = Join-Path $Script:RootDir "bin\launch.ps1"
    $Script:LogFilePath  = Join-Path $Script:RootDir "logs\play.log"
    $Script:CacheDirPath = Join-Path $Script:RootDir "cache"
}
Update-LarpPaths

# --- Helper: Read BUILD.txt ---
function Get-LarpBuildInfo {
    if (Test-Path $Script:BuildTxtPath) {
        $rawBuild = (Get-Content -Path $Script:BuildTxtPath -Raw -Encoding UTF8).Trim()
        if (-not [string]::IsNullOrWhiteSpace($rawBuild)) {
            return ($rawBuild -split "`r?`n")[0].Trim()
        }
    }
    return "larp (Windows x64)"
}

# --- Helper: Detect Primary Discrete GPU ---
$DetectedGpuName = "GPU non détecté"
$DetectedGpuVendor = "OTHER"
$DetectedGpuSeries = ""
try {
    $gpus = Get-CimInstance -ClassName Win32_VideoController -ErrorAction SilentlyContinue
    $discrete = $gpus | Where-Object { $_.Name -match "NVIDIA|Radeon|AMD|GeForce|RTX|GTX|RX " -and $_.Name -notmatch "Basic Display" } | Select-Object -First 1
    if (-not $discrete) { $discrete = $gpus | Select-Object -First 1 }
    if ($discrete -and $discrete.Name) {
        $DetectedGpuName = $discrete.Name.Trim()
        if ($DetectedGpuName -match "AMD|Radeon") {
            $DetectedGpuVendor = "AMD"
            if ($DetectedGpuName -match "RX\s*6\d{3}") { $DetectedGpuSeries = "RDNA2" }
            elseif ($DetectedGpuName -match "RX\s*7\d{3}") { $DetectedGpuSeries = "RDNA3" }
            elseif ($DetectedGpuName -match "RX\s*9\d{3}") { $DetectedGpuSeries = "RDNA4" }
        } elseif ($DetectedGpuName -match "NVIDIA|GeForce|RTX|GTX") {
            $DetectedGpuVendor = "NVIDIA"
        }
    }
} catch {}

# --- Helper: Parse options.ini ---
function Read-LarpOptions {
    param([string]$Path)
    $opts = @{
        frame_rate      = "60"
        stream_budget   = "default"
        wave_lanes      = "default"
        darner_mouse    = "off"
        fsr_fg_version  = "default"
        gpu_debug       = "off"
        heap_first_lane = "default"
    }
    if (Test-Path $Path) {
        foreach ($line in (Get-Content -Path $Path -Encoding UTF8)) {
            $trimmed = $line.Trim()
            if ($trimmed -eq "" -or $trimmed.StartsWith(";") -or $trimmed.StartsWith("#")) { continue }
            if ($trimmed -match "^([a-zA-Z0-9_]+)\s*=\s*(.+)$") {
                $k = $Matches[1].Trim().ToLower()
                $v = ($Matches[2] -split "[;#]")[0].Trim().ToLower()
                if ($opts.ContainsKey($k) -and $v -ne "") {
                    $opts[$k] = $v
                }
            }
        }
    }
    return $opts
}

# --- Helper: Save options.ini (preserving comments if file exists) ---
function Save-LarpOptions {
    param([string]$Path, [hashtable]$NewOpts)

    if (Test-Path $Path) {
        $lines = Get-Content -Path $Path -Encoding UTF8
        $updatedKeys = @{}
        $outLines = foreach ($line in $lines) {
            if ($line -match "^\s*([a-zA-Z0-9_]+)\s*=") {
                $k = $Matches[1].Trim().ToLower()
                if ($NewOpts.ContainsKey($k)) {
                    $updatedKeys[$k] = $true
                    "$k = $($NewOpts[$k])"
                    continue
                }
            }
            $line
        }
        foreach ($k in $NewOpts.Keys) {
            if (-not $updatedKeys.ContainsKey($k)) {
                $outLines += "$k = $($NewOpts[$k])"
            }
        }
        Set-Content -Path $Path -Value $outLines -Encoding UTF8
    } else {
        $template = @(
            "; Generated by larp Graphical Launcher"
            "frame_rate = $($NewOpts['frame_rate'])"
            "stream_budget = $($NewOpts['stream_budget'])"
            "wave_lanes = $($NewOpts['wave_lanes'])"
            "darner_mouse = $($NewOpts['darner_mouse'])"
            "fsr_fg_version = $($NewOpts['fsr_fg_version'])"
            "gpu_debug = $($NewOpts['gpu_debug'])"
            "heap_first_lane = $($NewOpts['heap_first_lane'])"
        )
        Set-Content -Path $Path -Value $template -Encoding UTF8
    }
}

# --- Helper: Game Directory Validation ---
function Get-ConfiguredGameDir {
    if (Test-Path $Script:GameDirFile) {
        $dir = (Get-Content -Path $Script:GameDirFile -Raw -Encoding UTF8).Trim()
        if (-not [string]::IsNullOrWhiteSpace($dir)) {
            return $dir
        }
    }
    return ""
}

function Test-ValidGameDir {
    param([string]$Dir)
    if ([string]::IsNullOrWhiteSpace($Dir)) { return $false }
    return (Test-Path (Join-Path $Dir "game_scarlett_master.exe"))
}

# --- WPF XAML Definition (DPI-Responsive, Zero Clipping) ---
[xml]$Xaml = @"
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="larp Launcher"
        Width="880"
        SizeToContent="Height"
        WindowStartupLocation="CenterScreen"
        WindowStyle="None"
        AllowsTransparency="True"
        Background="Transparent"
        ResizeMode="CanMinimize">

    <Window.Resources>
        <!-- Color Palette -->
        <SolidColorBrush x:Key="BgRoot" Color="#0E0D14"/>
        <SolidColorBrush x:Key="BgCard" Color="#161421"/>
        <SolidColorBrush x:Key="BgPill" Color="#1F1C2E"/>
        <SolidColorBrush x:Key="BgPillHover" Color="#2A263D"/>
        <SolidColorBrush x:Key="BorderSubtle" Color="#2A263D"/>
        <SolidColorBrush x:Key="AccentPurple" Color="#8B5CF6"/>
        <SolidColorBrush x:Key="AccentPurpleHover" Color="#7C3AED"/>
        <SolidColorBrush x:Key="AccentSoft" Color="#2B214A"/>
        <SolidColorBrush x:Key="TextPrimary" Color="#F4F3F8"/>
        <SolidColorBrush x:Key="TextSecondary" Color="#9E9AB0"/>
        <SolidColorBrush x:Key="TextMuted" Color="#6E6A80"/>
        <SolidColorBrush x:Key="StatusOk" Color="#34D399"/>
        <SolidColorBrush x:Key="StatusWarn" Color="#FBBF24"/>
        <SolidColorBrush x:Key="StatusErr" Color="#F87171"/>

        <!-- Segmented Pill RadioButton Style -->
        <Style x:Key="PillRadio" TargetType="RadioButton">
            <Setter Property="Foreground" Value="{StaticResource TextSecondary}"/>
            <Setter Property="Background" Value="{StaticResource BgPill}"/>
            <Setter Property="BorderBrush" Value="{StaticResource BorderSubtle}"/>
            <Setter Property="BorderThickness" Value="1"/>
            <Setter Property="FontFamily" Value="Segoe UI"/>
            <Setter Property="FontSize" Value="12"/>
            <Setter Property="FontWeight" Value="SemiBold"/>
            <Setter Property="Padding" Value="11,6"/>
            <Setter Property="Margin" Value="0,0,6,6"/>
            <Setter Property="Cursor" Value="Hand"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="RadioButton">
                        <Border x:Name="Bd"
                                Background="{TemplateBinding Background}"
                                BorderBrush="{TemplateBinding BorderBrush}"
                                BorderThickness="{TemplateBinding BorderThickness}"
                                CornerRadius="8"
                                Padding="{TemplateBinding Padding}">
                            <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
                        </Border>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter TargetName="Bd" Property="Background" Value="{StaticResource BgPillHover}"/>
                                <Setter Property="Foreground" Value="{StaticResource TextPrimary}"/>
                            </Trigger>
                            <Trigger Property="IsChecked" Value="True">
                                <Setter TargetName="Bd" Property="Background" Value="{StaticResource AccentSoft}"/>
                                <Setter TargetName="Bd" Property="BorderBrush" Value="{StaticResource AccentPurple}"/>
                                <Setter Property="Foreground" Value="#EDE9FE"/>
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <!-- Console Card RadioButton Style -->
        <Style x:Key="ConsoleCardRadio" TargetType="RadioButton">
            <Setter Property="Foreground" Value="{StaticResource TextPrimary}"/>
            <Setter Property="Background" Value="{StaticResource BgPill}"/>
            <Setter Property="BorderBrush" Value="{StaticResource BorderSubtle}"/>
            <Setter Property="BorderThickness" Value="1.5"/>
            <Setter Property="Padding" Value="12,9"/>
            <Setter Property="Cursor" Value="Hand"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="RadioButton">
                        <Border x:Name="Bd"
                                Background="{TemplateBinding Background}"
                                BorderBrush="{TemplateBinding BorderBrush}"
                                BorderThickness="{TemplateBinding BorderThickness}"
                                CornerRadius="10"
                                Padding="{TemplateBinding Padding}">
                            <ContentPresenter/>
                        </Border>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter TargetName="Bd" Property="Background" Value="{StaticResource BgPillHover}"/>
                            </Trigger>
                            <Trigger Property="IsChecked" Value="True">
                                <Setter TargetName="Bd" Property="Background" Value="{StaticResource AccentSoft}"/>
                                <Setter TargetName="Bd" Property="BorderBrush" Value="{StaticResource AccentPurple}"/>
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <!-- Secondary Button Style -->
        <Style x:Key="SecondaryBtn" TargetType="Button">
            <Setter Property="Foreground" Value="{StaticResource TextPrimary}"/>
            <Setter Property="Background" Value="{StaticResource BgPill}"/>
            <Setter Property="BorderBrush" Value="{StaticResource BorderSubtle}"/>
            <Setter Property="BorderThickness" Value="1"/>
            <Setter Property="FontFamily" Value="Segoe UI"/>
            <Setter Property="FontSize" Value="12"/>
            <Setter Property="FontWeight" Value="SemiBold"/>
            <Setter Property="Padding" Value="12,7"/>
            <Setter Property="Cursor" Value="Hand"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="Button">
                        <Border x:Name="Bd"
                                Background="{TemplateBinding Background}"
                                BorderBrush="{TemplateBinding BorderBrush}"
                                BorderThickness="{TemplateBinding BorderThickness}"
                                CornerRadius="8"
                                Padding="{TemplateBinding Padding}">
                            <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
                        </Border>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter TargetName="Bd" Property="Background" Value="{StaticResource BgPillHover}"/>
                                <Setter TargetName="Bd" Property="BorderBrush" Value="{StaticResource AccentPurple}"/>
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <!-- Primary Launch Button Style -->
        <Style x:Key="PrimaryLaunchBtn" TargetType="Button">
            <Setter Property="Foreground" Value="#FFFFFF"/>
            <Setter Property="Background" Value="{StaticResource AccentPurple}"/>
            <Setter Property="FontFamily" Value="Segoe UI"/>
            <Setter Property="FontSize" Value="14"/>
            <Setter Property="FontWeight" Value="Bold"/>
            <Setter Property="Padding" Value="24,10"/>
            <Setter Property="Cursor" Value="Hand"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="Button">
                        <Border x:Name="Bd"
                                Background="{TemplateBinding Background}"
                                CornerRadius="10"
                                Padding="{TemplateBinding Padding}">
                            <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
                        </Border>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter TargetName="Bd" Property="Background" Value="{StaticResource AccentPurpleHover}"/>
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <!-- Modern Switch CheckBox Style -->
        <Style x:Key="ModernToggle" TargetType="CheckBox">
            <Setter Property="Foreground" Value="{StaticResource TextPrimary}"/>
            <Setter Property="FontFamily" Value="Segoe UI"/>
            <Setter Property="FontSize" Value="12.5"/>
            <Setter Property="Cursor" Value="Hand"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="CheckBox">
                        <StackPanel Orientation="Horizontal" VerticalAlignment="Center">
                            <Border x:Name="Track" Width="38" Height="20" CornerRadius="10"
                                    Background="#272438" BorderBrush="#383352" BorderThickness="1"
                                    Margin="0,0,10,0">
                                <Ellipse x:Name="Thumb" Width="14" Height="14" Fill="#9E9AB0"
                                         HorizontalAlignment="Left" Margin="2,0,0,0"/>
                            </Border>
                            <ContentPresenter VerticalAlignment="Center"/>
                        </StackPanel>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsChecked" Value="True">
                                <Setter TargetName="Track" Property="Background" Value="{StaticResource AccentPurple}"/>
                                <Setter TargetName="Track" Property="BorderBrush" Value="{StaticResource AccentPurple}"/>
                                <Setter TargetName="Thumb" Property="Fill" Value="#FFFFFF"/>
                                <Setter TargetName="Thumb" Property="HorizontalAlignment" Value="Right"/>
                                <Setter TargetName="Thumb" Property="Margin" Value="0,0,2,0"/>
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>
    </Window.Resources>

    <!-- Main Outer Rounded Container -->
    <Border Background="{StaticResource BgRoot}"
            BorderBrush="{StaticResource BorderSubtle}"
            BorderThickness="1.5"
            CornerRadius="14"
            Margin="10">
        <Border.Effect>
            <DropShadowEffect BlurRadius="18" ShadowDepth="4" Opacity="0.55" Color="#000000"/>
        </Border.Effect>

        <Grid Margin="22,18,22,20">
            <Grid.RowDefinitions>
                <RowDefinition Height="Auto"/>
                <RowDefinition Height="Auto"/>
                <RowDefinition Height="Auto"/>
                <RowDefinition Height="Auto"/>
                <RowDefinition Height="Auto"/>
            </Grid.RowDefinitions>

            <!-- ROW 0: Draggable Title Bar -->
            <Grid x:Name="TitleBar" Grid.Row="0" Background="Transparent" Margin="0,0,0,14">
                <Grid.ColumnDefinitions>
                    <ColumnDefinition Width="*"/>
                    <ColumnDefinition Width="Auto"/>
                </Grid.ColumnDefinitions>

                <StackPanel Grid.Column="0" Margin="0,0,12,0">
                    <StackPanel Orientation="Horizontal" VerticalAlignment="Center">
                        <Border Background="{StaticResource AccentSoft}" BorderBrush="{StaticResource AccentPurple}"
                                BorderThickness="1" CornerRadius="6" Padding="7,2" Margin="0,0,10,0">
                            <TextBlock Text="LARP" Foreground="#C4B5FD" FontFamily="Segoe UI" FontWeight="Bold" FontSize="11"/>
                        </Border>
                        <TextBlock Text="Launcher" Foreground="{StaticResource TextPrimary}"
                                   FontFamily="Segoe UI" FontSize="20" FontWeight="Bold"/>
                    </StackPanel>
                    <StackPanel Orientation="Horizontal" Margin="0,4,0,0">
                        <TextBlock x:Name="TxtGpuInfo" Text="GPU : ..." Foreground="{StaticResource TextSecondary}" FontSize="11.5"/>
                        <TextBlock Text="  •  " Foreground="{StaticResource TextMuted}" FontSize="11.5"/>
                        <TextBlock x:Name="TxtBuildInfo" Text="Build : ..." Foreground="{StaticResource TextMuted}" FontSize="11.5"/>
                    </StackPanel>
                </StackPanel>

                <!-- Window Controls -->
                <StackPanel Grid.Column="1" Orientation="Horizontal" VerticalAlignment="Top">
                    <Button x:Name="BtnMin" Content="—" Style="{StaticResource SecondaryBtn}" Padding="10,4" Margin="0,0,6,0" ToolTip="Réduire"/>
                    <Button x:Name="BtnClose" Content="✕" Style="{StaticResource SecondaryBtn}" Padding="10,4" ToolTip="Fermer"/>
                </StackPanel>
            </Grid>

            <!-- ROW 1: Larp Engine Folder Warning (Visible only if bin\launch.ps1 not found yet) -->
            <Border x:Name="BannerLarpMissing" Grid.Row="1" Visibility="Collapsed"
                    Background="#2A1721" BorderBrush="#F87171" BorderThickness="1"
                    CornerRadius="10" Padding="14,10" Margin="0,0,0,12">
                <Grid>
                    <Grid.ColumnDefinitions>
                        <ColumnDefinition Width="*"/>
                        <ColumnDefinition Width="Auto"/>
                    </Grid.ColumnDefinitions>
                    <StackPanel Grid.Column="0" VerticalAlignment="Center" Margin="0,0,12,0">
                        <TextBlock Text="Dossier moteur Larp (bin\launch.ps1) introuvable" Foreground="#FCA5A5" FontWeight="Bold" FontSize="12.5"/>
                        <TextBlock x:Name="TxtLarpRootPath" Text="Sélectionnez le dossier Larp contenant bin\launch.ps1 et bin\larp.exe"
                                   Foreground="#FECACA" FontSize="11.5" TextWrapping="Wrap" Margin="0,2,0,0"/>
                    </StackPanel>
                    <Button x:Name="BtnBrowseLarp" Grid.Column="1" Content="Choisir dossier Larp..." Style="{StaticResource SecondaryBtn}" VerticalAlignment="Center"/>
                </Grid>
            </Border>

            <!-- ROW 2: Game Directory Card -->
            <Border Grid.Row="2" Background="{StaticResource BgCard}" BorderBrush="{StaticResource BorderSubtle}"
                    BorderThickness="1" CornerRadius="10" Padding="14,11" Margin="0,0,0,14">
                <Grid>
                    <Grid.ColumnDefinitions>
                        <ColumnDefinition Width="*"/>
                        <ColumnDefinition Width="Auto"/>
                    </Grid.ColumnDefinitions>

                    <StackPanel Grid.Column="0" VerticalAlignment="Center" Margin="0,0,14,0">
                        <StackPanel Orientation="Horizontal">
                            <TextBlock Text="Dossier du jeu" Foreground="{StaticResource TextPrimary}" FontWeight="SemiBold" FontSize="12.5"/>
                            <TextBlock x:Name="TxtGameStatus" Text="  •  Vérification..." Foreground="{StaticResource StatusWarn}" FontSize="12" FontWeight="SemiBold"/>
                        </StackPanel>
                        <TextBlock x:Name="TxtGamePath" Text="Aucun dossier sélectionné (game_scarlett_master.exe)"
                                   Foreground="{StaticResource TextSecondary}" FontSize="11.5" TextTrimming="CharacterEllipsis" Margin="0,3,0,0"/>
                    </StackPanel>

                    <Button x:Name="BtnBrowseGame" Grid.Column="1" Content="Parcourir..." Style="{StaticResource SecondaryBtn}" VerticalAlignment="Center"/>
                </Grid>
            </Border>

            <!-- ROW 3: Main Settings Area -->
            <Grid Grid.Row="3">
                <Grid.ColumnDefinitions>
                    <ColumnDefinition Width="*"/>
                    <ColumnDefinition Width="14"/>
                    <ColumnDefinition Width="*"/>
                </Grid.ColumnDefinitions>

                <!-- LEFT COLUMN: Essential Settings -->
                <Border Grid.Column="0" Background="{StaticResource BgCard}" BorderBrush="{StaticResource BorderSubtle}"
                        BorderThickness="1" CornerRadius="10" Padding="16,14">
                    <StackPanel>
                        <TextBlock Text="ESSENTIEL" Foreground="#A78BFA" FontSize="11" FontWeight="Bold" Margin="0,0,0,10"/>

                        <!-- Target Console -->
                        <TextBlock Text="Profil Console" Foreground="{StaticResource TextPrimary}" FontSize="12.5" FontWeight="SemiBold" Margin="0,0,0,6"/>
                        <Grid Margin="0,0,0,14">
                            <Grid.ColumnDefinitions>
                                <ColumnDefinition Width="*"/>
                                <ColumnDefinition Width="8"/>
                                <ColumnDefinition Width="*"/>
                            </Grid.ColumnDefinitions>

                            <RadioButton x:Name="RbSeriesX" Grid.Column="0" Style="{StaticResource ConsoleCardRadio}" GroupName="Console" IsChecked="True">
                                <StackPanel>
                                    <TextBlock Text="Series X" FontWeight="Bold" FontSize="13"/>
                                    <TextBlock Text="Qualité max (16 Go+ VRAM)" Foreground="{StaticResource TextSecondary}" FontSize="11" TextWrapping="Wrap" Margin="0,2,0,0"/>
                                </StackPanel>
                            </RadioButton>

                            <RadioButton x:Name="RbSeriesS" Grid.Column="2" Style="{StaticResource ConsoleCardRadio}" GroupName="Console">
                                <StackPanel>
                                    <TextBlock Text="Series S" FontWeight="Bold" FontSize="13"/>
                                    <TextBlock Text="Léger (8–12 Go VRAM)" Foreground="{StaticResource TextSecondary}" FontSize="11" TextWrapping="Wrap" Margin="0,2,0,0"/>
                                </StackPanel>
                            </RadioButton>
                        </Grid>

                        <!-- Frame Rate -->
                        <TextBlock Text="Limite d'images par seconde (FPS)" Foreground="{StaticResource TextPrimary}" FontSize="12.5" FontWeight="SemiBold" Margin="0,0,0,6"/>
                        <WrapPanel Margin="0,0,0,8">
                            <RadioButton x:Name="RbFps30" Content="30 FPS" Style="{StaticResource PillRadio}" GroupName="FPS"/>
                            <RadioButton x:Name="RbFps40" Content="40 FPS" Style="{StaticResource PillRadio}" GroupName="FPS"/>
                            <RadioButton x:Name="RbFps60" Content="60 FPS" Style="{StaticResource PillRadio}" GroupName="FPS" IsChecked="True"/>
                        </WrapPanel>

                        <!-- VRAM Streaming Budget -->
                        <TextBlock Text="Budget mémoire textures (VRAM)" Foreground="{StaticResource TextPrimary}" FontSize="12.5" FontWeight="SemiBold" Margin="0,0,0,6"/>
                        <WrapPanel Margin="0,0,0,10">
                            <RadioButton x:Name="RbVramAuto" Content="Auto" Style="{StaticResource PillRadio}" GroupName="VRAM" IsChecked="True" ToolTip="Budget par défaut de la console"/>
                            <RadioButton x:Name="RbVram2000" Content="2000 Mo" Style="{StaticResource PillRadio}" GroupName="VRAM" ToolTip="Recommandé pour cartes 8 Go VRAM (RX 7600, RTX 4060...)"/>
                            <RadioButton x:Name="RbVram3000" Content="3000 Mo" Style="{StaticResource PillRadio}" GroupName="VRAM" ToolTip="Recommandé pour cartes 10–12 Go VRAM"/>
                            <RadioButton x:Name="RbVram4500" Content="4500 Mo" Style="{StaticResource PillRadio}" GroupName="VRAM" ToolTip="Budget élevé"/>
                        </WrapPanel>

                        <!-- Toggles: Darner Mouse & Intro Video -->
                        <CheckBox x:Name="ChkDarnerMouse" Content="Caméra souris 1:1 (Darner)" Style="{StaticResource ModernToggle}" Margin="0,2,0,10"
                                  ToolTip="Active la caméra souris brute 1:1 (F6 pour capturer/libérer la souris)"/>
                        <CheckBox x:Name="ChkIntroVideo" Content="Vidéo d'introduction au démarrage" Style="{StaticResource ModernToggle}"
                                  ToolTip="Ajoute l'argument -Intro au lancement"/>
                    </StackPanel>
                </Border>

                <!-- RIGHT COLUMN: GPU & Compatibility Options -->
                <Border Grid.Column="2" Background="{StaticResource BgCard}" BorderBrush="{StaticResource BorderSubtle}"
                        BorderThickness="1" CornerRadius="10" Padding="16,14">
                    <StackPanel>
                        <Grid Margin="0,0,0,10">
                            <Grid.ColumnDefinitions>
                                <ColumnDefinition Width="*"/>
                                <ColumnDefinition Width="Auto"/>
                            </Grid.ColumnDefinitions>
                            <TextBlock Grid.Column="0" Text="COMPATIBILITÉ GPU &amp; AVANCÉ" Foreground="#A78BFA" FontSize="11" FontWeight="Bold"
                                       VerticalAlignment="Center" Margin="0,0,8,0"/>
                            <Button x:Name="BtnAutoGpu" Grid.Column="1" Content="Auto-config GPU" Style="{StaticResource SecondaryBtn}"
                                    Padding="10,4" FontSize="11"
                                    ToolTip="Applique les réglages optimaux selon votre carte graphique détectée"/>
                        </Grid>

                        <!-- AMD Crash Fix (heap_first_lane) -->
                        <TextBlock Text="Correctif crash AMD (heap_first_lane)" Foreground="{StaticResource TextPrimary}" FontSize="12.5" FontWeight="SemiBold" Margin="0,0,0,5"/>
                        <WrapPanel Margin="0,0,0,6">
                            <RadioButton x:Name="RbHeapDefault" Content="Auto" Style="{StaticResource PillRadio}" GroupName="Heap" IsChecked="True" ToolTip="Actif automatiquement sur RX 6000"/>
                            <RadioButton x:Name="RbHeapOn" Content="Activé" Style="{StaticResource PillRadio}" GroupName="Heap" ToolTip="Force le correctif sur AMD RX 6000/7000/9000"/>
                            <RadioButton x:Name="RbHeapOff" Content="Désactivé" Style="{StaticResource PillRadio}" GroupName="Heap"/>
                        </WrapPanel>

                        <!-- Shader Wave Width (wave_lanes) -->
                        <TextBlock Text="Largeur d'onde shaders (wave_lanes)" Foreground="{StaticResource TextPrimary}" FontSize="12.5" FontWeight="SemiBold" Margin="0,0,0,5"/>
                        <WrapPanel Margin="0,0,0,6">
                            <RadioButton x:Name="RbWaveDefault" Content="Auto" Style="{StaticResource PillRadio}" GroupName="Wave" IsChecked="True"/>
                            <RadioButton x:Name="RbWave32" Content="32 lanes" Style="{StaticResource PillRadio}" GroupName="Wave" ToolTip="Recommandé si écran noir sur AMD RX 9000"/>
                            <RadioButton x:Name="RbWave64" Content="64 lanes" Style="{StaticResource PillRadio}" GroupName="Wave"/>
                        </WrapPanel>

                        <!-- FSR Frame Gen Version -->
                        <TextBlock Text="Version FSR Frame Generation" Foreground="{StaticResource TextPrimary}" FontSize="12.5" FontWeight="SemiBold" Margin="0,0,0,5"/>
                        <WrapPanel Margin="0,0,0,6">
                            <RadioButton x:Name="RbFsrDefault" Content="Auto" Style="{StaticResource PillRadio}" GroupName="Fsr" IsChecked="True"/>
                            <RadioButton x:Name="RbFsr31" Content="FSR 3.1" Style="{StaticResource PillRadio}" GroupName="Fsr" ToolTip="Corrige l'écran noir avec Frame Gen sur RX 9000"/>
                            <RadioButton x:Name="RbFsr40" Content="FSR 4.0" Style="{StaticResource PillRadio}" GroupName="Fsr"/>
                        </WrapPanel>

                        <!-- GPU Debug Logs -->
                        <TextBlock Text="Diagnostic crash GPU (DRED)" Foreground="{StaticResource TextPrimary}" FontSize="12.5" FontWeight="SemiBold" Margin="0,0,0,5"/>
                        <WrapPanel Margin="0,0,0,6">
                            <RadioButton x:Name="RbDebugOff" Content="Désactivé (Rapide)" Style="{StaticResource PillRadio}" GroupName="Debug" IsChecked="True"/>
                            <RadioButton x:Name="RbDebugOn" Content="Activé (Logs)" Style="{StaticResource PillRadio}" GroupName="Debug" ToolTip="Écrit les détails GPU dans logs\play.log en cas de crash"/>
                        </WrapPanel>

                        <!-- Quick Utility Links -->
                        <WrapPanel Margin="0,4,0,0">
                            <Button x:Name="BtnEditBindings" Content="Touches (bindings.ini)" Style="{StaticResource SecondaryBtn}" Padding="10,5" FontSize="11.5" Margin="0,0,6,0"/>
                            <Button x:Name="BtnClearCache" Content="Vider cache" Style="{StaticResource SecondaryBtn}" Padding="10,5" FontSize="11.5" ToolTip="Supprime le dossier cache\ pour recompiler les shaders"/>
                        </WrapPanel>
                    </StackPanel>
                </Border>
            </Grid>

            <!-- ROW 4: Bottom Action Bar -->
            <Grid Grid.Row="4" Margin="0,16,0,0">
                <Grid.ColumnDefinitions>
                    <ColumnDefinition Width="Auto"/>
                    <ColumnDefinition Width="*"/>
                    <ColumnDefinition Width="Auto"/>
                </Grid.ColumnDefinitions>

                <StackPanel Grid.Column="0" Orientation="Horizontal" VerticalAlignment="Center">
                    <Button x:Name="BtnOpenFolder" Content="Dossier Larp" Style="{StaticResource SecondaryBtn}" Margin="0,0,8,0"/>
                    <Button x:Name="BtnOpenLog" Content="play.log" Style="{StaticResource SecondaryBtn}"/>
                </StackPanel>

                <TextBlock x:Name="TxtToast" Grid.Column="1" Text="" Foreground="{StaticResource StatusOk}"
                           FontSize="12" FontWeight="SemiBold" HorizontalAlignment="Center" VerticalAlignment="Center" Margin="8,0"/>

                <StackPanel Grid.Column="2" Orientation="Horizontal" VerticalAlignment="Center">
                    <Button x:Name="BtnSaveOnly" Content="Enregistrer" Style="{StaticResource SecondaryBtn}" Margin="0,0,10,0"/>
                    <Button x:Name="BtnPlay" Content="▶  JOUER" Style="{StaticResource PrimaryLaunchBtn}"/>
                </StackPanel>
            </Grid>
        </Grid>
    </Border>
</Window>
"@

# --- Load XAML Window ---
$Reader = New-Object System.Xml.XmlNodeReader $Xaml
$Window = [Windows.Markup.XamlReader]::Load($Reader)

# --- Bind Controls ---
$TitleBar          = $Window.FindName("TitleBar")
$BtnMin            = $Window.FindName("BtnMin")
$BtnClose          = $Window.FindName("BtnClose")
$TxtGpuInfo        = $Window.FindName("TxtGpuInfo")
$TxtBuildInfo      = $Window.FindName("TxtBuildInfo")
$BannerLarpMissing = $Window.FindName("BannerLarpMissing")
$TxtLarpRootPath   = $Window.FindName("TxtLarpRootPath")
$BtnBrowseLarp     = $Window.FindName("BtnBrowseLarp")
$TxtGameStatus     = $Window.FindName("TxtGameStatus")
$TxtGamePath       = $Window.FindName("TxtGamePath")
$BtnBrowseGame     = $Window.FindName("BtnBrowseGame")

$RbSeriesX         = $Window.FindName("RbSeriesX")
$RbSeriesS         = $Window.FindName("RbSeriesS")
$RbFps30           = $Window.FindName("RbFps30")
$RbFps40           = $Window.FindName("RbFps40")
$RbFps60           = $Window.FindName("RbFps60")
$RbVramAuto        = $Window.FindName("RbVramAuto")
$RbVram2000        = $Window.FindName("RbVram2000")
$RbVram3000        = $Window.FindName("RbVram3000")
$RbVram4500        = $Window.FindName("RbVram4500")
$ChkDarnerMouse    = $Window.FindName("ChkDarnerMouse")
$ChkIntroVideo     = $Window.FindName("ChkIntroVideo")

$BtnAutoGpu        = $Window.FindName("BtnAutoGpu")
$RbHeapDefault     = $Window.FindName("RbHeapDefault")
$RbHeapOn          = $Window.FindName("RbHeapOn")
$RbHeapOff         = $Window.FindName("RbHeapOff")
$RbWaveDefault     = $Window.FindName("RbWaveDefault")
$RbWave32          = $Window.FindName("RbWave32")
$RbWave64          = $Window.FindName("RbWave64")
$RbFsrDefault      = $Window.FindName("RbFsrDefault")
$RbFsr31           = $Window.FindName("RbFsr31")
$RbFsr40           = $Window.FindName("RbFsr40")
$RbDebugOff        = $Window.FindName("RbDebugOff")
$RbDebugOn         = $Window.FindName("RbDebugOn")

$BtnEditBindings   = $Window.FindName("BtnEditBindings")
$BtnClearCache     = $Window.FindName("BtnClearCache")
$BtnOpenFolder     = $Window.FindName("BtnOpenFolder")
$BtnOpenLog        = $Window.FindName("BtnOpenLog")
$TxtToast          = $Window.FindName("TxtToast")
$BtnSaveOnly       = $Window.FindName("BtnSaveOnly")
$BtnPlay           = $Window.FindName("BtnPlay")

$Script:CustomStreamBudget = $null

function Show-Toast {
    param([string]$Message, [string]$ColorHex = "#34D399")
    $TxtToast.Text = $Message
    $TxtToast.Foreground = (New-Object System.Windows.Media.BrushConverter).ConvertFromString($ColorHex)
}

function Refresh-LarpEngineStatus {
    $TxtBuildInfo.Text = Get-LarpBuildInfo
    if (Test-Path $Script:LaunchScript) {
        $BannerLarpMissing.Visibility = "Collapsed"
    } else {
        $BannerLarpMissing.Visibility = "Visible"
        $TxtLarpRootPath.Text = "Dossier actuel ($($Script:RootDir)) ne contient pas bin\launch.ps1. Cliquez sur Choisir dossier Larp..."
    }
}

function Refresh-GameDirUI {
    $dir = Get-ConfiguredGameDir
    if (Test-ValidGameDir $dir) {
        $TxtGamePath.Text = $dir
        $TxtGameStatus.Text = "  •  Prêt (game_scarlett_master.exe trouvé)"
        $TxtGameStatus.Foreground = (New-Object System.Windows.Media.BrushConverter).ConvertFromString("#34D399")
    } elseif (-not [string]::IsNullOrWhiteSpace($dir)) {
        $TxtGamePath.Text = $dir
        $TxtGameStatus.Text = "  •  game_scarlett_master.exe introuvable"
        $TxtGameStatus.Foreground = (New-Object System.Windows.Media.BrushConverter).ConvertFromString("#FBBF24")
    } else {
        $TxtGamePath.Text = "Cliquez sur Parcourir pour indiquer le dossier du jeu"
        $TxtGameStatus.Text = "  •  Non configuré"
        $TxtGameStatus.Foreground = (New-Object System.Windows.Media.BrushConverter).ConvertFromString("#FBBF24")
    }
}

function Load-OptionsIntoUI {
    $opts = Read-LarpOptions -Path $Script:OptionsPath

    switch ($opts["frame_rate"]) {
        "30" { $RbFps30.IsChecked = $true }
        "40" { $RbFps40.IsChecked = $true }
        default { $RbFps60.IsChecked = $true }
    }

    $sb = $opts["stream_budget"]
    switch ($sb) {
        "default" { $RbVramAuto.IsChecked = $true }
        "2000"    { $RbVram2000.IsChecked = $true }
        "3000"    { $RbVram3000.IsChecked = $true }
        "4500"    { $RbVram4500.IsChecked = $true }
        default   {
            $Script:CustomStreamBudget = $sb
            $RbVramAuto.IsChecked = $true
        }
    }

    $ChkDarnerMouse.IsChecked = ($opts["darner_mouse"] -eq "on")

    switch ($opts["heap_first_lane"]) {
        "on"  { $RbHeapOn.IsChecked = $true }
        "off" { $RbHeapOff.IsChecked = $true }
        default { $RbHeapDefault.IsChecked = $true }
    }

    switch ($opts["wave_lanes"]) {
        "32" { $RbWave32.IsChecked = $true }
        "64" { $RbWave64.IsChecked = $true }
        default { $RbWaveDefault.IsChecked = $true }
    }

    switch ($opts["fsr_fg_version"]) {
        "3.1" { $RbFsr31.IsChecked = $true }
        "4.0" { $RbFsr40.IsChecked = $true }
        default { $RbFsrDefault.IsChecked = $true }
    }

    if ($opts["gpu_debug"] -eq "on") {
        $RbDebugOn.IsChecked = $true
    } else {
        $RbDebugOff.IsChecked = $true
    }
}

function Get-OptionsFromUI {
    $fps = if ($RbFps30.IsChecked) { "30" } elseif ($RbFps40.IsChecked) { "40" } else { "60" }

    $vram = if ($RbVram2000.IsChecked) { "2000" }
            elseif ($RbVram3000.IsChecked) { "3000" }
            elseif ($RbVram4500.IsChecked) { "4500" }
            elseif ($Script:CustomStreamBudget) { $Script:CustomStreamBudget }
            else { "default" }

    $mouse = if ($ChkDarnerMouse.IsChecked) { "on" } else { "off" }

    $heap = if ($RbHeapOn.IsChecked) { "on" } elseif ($RbHeapOff.IsChecked) { "off" } else { "default" }
    $wave = if ($RbWave32.IsChecked) { "32" } elseif ($RbWave64.IsChecked) { "64" } else { "default" }
    $fsr  = if ($RbFsr31.IsChecked) { "3.1" } elseif ($RbFsr40.IsChecked) { "4.0" } else { "default" }
    $dbg  = if ($RbDebugOn.IsChecked) { "on" } else { "off" }

    return @{
        frame_rate      = $fps
        stream_budget   = $vram
        wave_lanes      = $wave
        darner_mouse    = $mouse
        fsr_fg_version  = $fsr
        gpu_debug       = $dbg
        heap_first_lane = $heap
    }
}

# --- Initialize Header & State ---
$TxtGpuInfo.Text = "GPU : $DetectedGpuName"
Refresh-LarpEngineStatus
Refresh-GameDirUI
Load-OptionsIntoUI

# --- Window Drag & Controls ---
$TitleBar.Add_MouseLeftButtonDown({
    if ($_.ButtonState -eq "Pressed") { $Window.DragMove() }
})
$BtnMin.Add_Click({ $Window.WindowState = "Minimized" })
$BtnClose.Add_Click({ $Window.Close() })

# --- Browse Larp Engine Folder (fallback if launched outside Larp\) ---
$BtnBrowseLarp.Add_Click({
    $dialog = New-Object System.Windows.Forms.FolderBrowserDialog
    $dialog.Description = "Sélectionnez le dossier racine de Larp (contenant bin\launch.ps1)"
    $dialog.ShowNewFolderButton = $false
    if ($dialog.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) {
        $chosen = $dialog.SelectedPath
        if (Test-Path (Join-Path $chosen "bin\launch.ps1")) {
            $Script:RootDir = $chosen
            Update-LarpPaths
            Refresh-LarpEngineStatus
            Refresh-GameDirUI
            Load-OptionsIntoUI
            Show-Toast "Dossier Larp détecté !"
        } else {
            [System.Windows.MessageBox]::Show(
                "Le fichier 'bin\launch.ps1' est introuvable dans :`n$chosen",
                "Dossier Larp invalide",
                [System.Windows.MessageBoxButton]::OK,
                [System.Windows.MessageBoxImage]::Warning
            ) | Out-Null
        }
    }
})

# --- Browse Game Folder ---
$BtnBrowseGame.Add_Click({
    $dialog = New-Object System.Windows.Forms.FolderBrowserDialog
    $dialog.Description = "Sélectionnez le dossier contenant game_scarlett_master.exe"
    $dialog.ShowNewFolderButton = $false
    $current = Get-ConfiguredGameDir
    if (Test-Path $current) { $dialog.SelectedPath = $current }

    if ($dialog.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) {
        $chosen = $dialog.SelectedPath
        if (Test-ValidGameDir $chosen) {
            Set-Content -Path $Script:GameDirFile -Value $chosen -Encoding UTF8
            Refresh-GameDirUI
            Show-Toast "Dossier du jeu enregistré !"
        } else {
            [System.Windows.MessageBox]::Show(
                "Le fichier 'game_scarlett_master.exe' est introuvable dans :`n$chosen`n`nVeuillez choisir le dossier racine du jeu.",
                "Dossier invalide",
                [System.Windows.MessageBoxButton]::OK,
                [System.Windows.MessageBoxImage]::Warning
            ) | Out-Null
        }
    }
})

# --- Auto-configure GPU Preset ---
$BtnAutoGpu.Add_Click({
    $Script:CustomStreamBudget = $null
    if ($DetectedGpuVendor -eq "AMD") {
        $RbHeapOn.IsChecked = $true
        if ($DetectedGpuSeries -eq "RDNA4") {
            $RbWave32.IsChecked = $true
            $RbFsr31.IsChecked = $true
            Show-Toast "Profil AMD RDNA 4 appliqué (wave 32 + FSR 3.1)"
        } elseif ($DetectedGpuSeries -eq "RDNA3") {
            $RbWaveDefault.IsChecked = $true
            $RbFsrDefault.IsChecked = $true
            $RbVram2000.IsChecked = $true
            $RbSeriesS.IsChecked = $true
            Show-Toast "Profil AMD RX 7000 appliqué (Series S + 2000 Mo VRAM)"
        } else {
            $RbWaveDefault.IsChecked = $true
            $RbFsrDefault.IsChecked = $true
            Show-Toast "Profil AMD Radeon appliqué (heap_first_lane activé)"
        }
    } elseif ($DetectedGpuVendor -eq "NVIDIA") {
        $RbHeapOff.IsChecked = $true
        $RbWaveDefault.IsChecked = $true
        $RbFsrDefault.IsChecked = $true
        Show-Toast "Profil NVIDIA appliqué (réglages natifs)"
    } else {
        $RbHeapDefault.IsChecked = $true
        $RbWaveDefault.IsChecked = $true
        $RbFsrDefault.IsChecked = $true
        Show-Toast "Réglages automatiques restaurés"
    }
})

# --- Utility Buttons ---
$BtnEditBindings.Add_Click({
    if (Test-Path $Script:BindingsPath) {
        Start-Process notepad.exe -ArgumentList "`"$($Script:BindingsPath)`""
    } else {
        Show-Toast "bindings.ini introuvable" "#FBBF24"
    }
})

$BtnClearCache.Add_Click({
    if (-not (Test-Path $Script:CacheDirPath)) {
        Show-Toast "Le dossier cache est déjà vide" "#9E9AB0"
        return
    }
    $res = [System.Windows.MessageBox]::Show(
        "Supprimer le cache de shaders ($($Script:CacheDirPath)) ?`n`nLa prochaine compilation prendra 20 à 30 minutes (utile après une mise à jour ou un changement de wave_lanes).",
        "Vider le cache shaders",
        [System.Windows.MessageBoxButton]::YesNo,
        [System.Windows.MessageBoxImage]::Question
    )
    if ($res -eq [System.Windows.MessageBoxResult]::Yes) {
        Remove-Item -Path $Script:CacheDirPath -Recurse -Force -ErrorAction SilentlyContinue
        Show-Toast "Cache shaders supprimé"
    }
})

$BtnOpenFolder.Add_Click({
    Start-Process explorer.exe -ArgumentList "`"$($Script:RootDir)`""
})

$BtnOpenLog.Add_Click({
    if (Test-Path $Script:LogFilePath) {
        Start-Process notepad.exe -ArgumentList "`"$($Script:LogFilePath)`""
    } else {
        Show-Toast "Aucun fichier logs\play.log trouvé" "#FBBF24"
    }
})

# --- Save Only ---
$BtnSaveOnly.Add_Click({
    $opts = Get-OptionsFromUI
    Save-LarpOptions -Path $Script:OptionsPath -NewOpts $opts
    Show-Toast "options.ini enregistré !"
})

# --- Play / Launch Game ---
$BtnPlay.Add_Click({
    if (-not (Test-Path $Script:LaunchScript)) {
        [System.Windows.MessageBox]::Show(
            "Script de lancement introuvable :`n$($Script:LaunchScript)`n`nCopiez launcher.cmd et bin\launcher.ps1 dans votre dossier Larp (celui qui contient bin\larp.exe et bin\launch.ps1), ou cliquez sur 'Choisir dossier Larp...'.",
            "Dossier Larp non trouvé",
            [System.Windows.MessageBoxButton]::OK,
            [System.Windows.MessageBoxImage]::Warning
        ) | Out-Null
        return
    }

    $gameDir = Get-ConfiguredGameDir
    if (-not (Test-ValidGameDir $gameDir)) {
        [System.Windows.MessageBox]::Show(
            "Veuillez d'abord sélectionner le dossier du jeu contenant 'game_scarlett_master.exe'.",
            "Dossier du jeu manquant",
            [System.Windows.MessageBoxButton]::OK,
            [System.Windows.MessageBoxImage]::Warning
        ) | Out-Null
        return
    }

    $opts = Get-OptionsFromUI
    Save-LarpOptions -Path $Script:OptionsPath -NewOpts $opts

    $launchArgs = @(
        "-NoProfile",
        "-ExecutionPolicy", "Bypass",
        "-File", "`"$PSCommandPath`"",
        "-ConsoleArt",
        "-TargetLaunchScript", "`"$($Script:LaunchScript)`""
    )
    if ($RbSeriesS.IsChecked) {
        $launchArgs += "-SeriesS"
    }
    if ($ChkIntroVideo.IsChecked) {
        $launchArgs += "-Intro"
    }

    $Window.Hide()
    try {
        Start-Process powershell.exe -ArgumentList $launchArgs -WorkingDirectory $Script:RootDir
    } finally {
        $Window.Close()
    }
})

# Show GUI
$Window.ShowDialog() | Out-Null
