$ErrorActionPreference = 'Stop'

cd C:\PROJECT\onjek_app

$path = ".\lib\main.dart"
$backup = ".\lib\main.dart.backup_login_exact"

Copy-Item -LiteralPath $path -Destination $backup -Force

$content = Get-Content -LiteralPath $path -Raw

# IMPORTANT:
# Find build() ONLY after _LoginPageState.
$loginStateMarker = "class _LoginPageState extends State<LoginPage> {"
$loginStateStart = $content.IndexOf($loginStateMarker)

if ($loginStateStart -lt 0) {
    throw "_LoginPageState tidak ditemukan. File tidak diubah."
}

$buildMarker = "  @override`r`n  Widget build(BuildContext context)"
$buildStart = $content.IndexOf($buildMarker, $loginStateStart)

if ($buildStart -lt 0) {
    $buildMarker = "  @override`n  Widget build(BuildContext context)"
    $buildStart = $content.IndexOf($buildMarker, $loginStateStart)
}

if ($buildStart -lt 0) {
    throw "build() milik LoginPage tidak ditemukan. File tidak diubah."
}

$loginCardMarker = "  Widget _loginCard()"
$loginCardStart = $content.IndexOf($loginCardMarker, $buildStart)

if ($loginCardStart -lt 0) {
    throw "_loginCard() tidak ditemukan. File tidak diubah."
}

$newBuild = @'
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF004F31),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final availableHeight = constraints.maxHeight;

            const footerHeight = 42.0;
            final contentHeight =
                availableHeight - footerHeight;

            // Asset asli 1024 x 1536 = rasio 2:3.
            // Logo ONJEK + ECOSYSTEM + slogan +
            // Aman/Cepat/Nyaman + driver sudah menyatu
            // di dalam asset.
            final heroHeight = (contentHeight * .52)
                .clamp(300.0, 390.0);

            return Column(
              children: [
                Expanded(
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Positioned(
                        top: 0,
                        left: 0,
                        right: 0,
                        height: heroHeight,
                        child: ClipRRect(
                          borderRadius:
                              const BorderRadius.vertical(
                            bottom: Radius.circular(30),
                          ),
                          child: Image.asset(
                            'assets/images/onjek_login_hero.png',
                            fit: BoxFit.cover,
                            alignment: Alignment.topCenter,
                          ),
                        ),
                      ),
                      Positioned(
                        left: 14,
                        right: 14,
                        bottom: 8,
                        child: _loginCard(),
                      ),
                    ],
                  ),
                ),
                const SizedBox(
                  height: footerHeight,
                  child: Column(
                    mainAxisAlignment:
                        MainAxisAlignment.center,
                    children: [
                      Text(
                        'ONJEK ecosystem',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: .2,
                          color: Colors.white,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Â© 2026 ONJEK ecosystem. All rights reserved.',
                        style: TextStyle(
                          fontSize: 7.5,
                          color: Color(0xFFB8CEC2),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

'@

$content = $content.Substring(0, $buildStart) +
           $newBuild +
           $content.Substring($loginCardStart)

# Remove the large duplicate "Masuk ke ONJEK" heading ONLY inside _loginCard.
$cardStart = $content.IndexOf($loginCardMarker, $loginStateStart)
$cardEndMarker = "  Widget _premiumField("
$cardEnd = $content.IndexOf($cardEndMarker, $cardStart)

if ($cardStart -lt 0 -or $cardEnd -lt 0) {
    throw "Batas _loginCard() tidak ditemukan. File tidak diubah."
}

$card = $content.Substring($cardStart, $cardEnd - $cardStart)

$headingPattern = '(?s)\s*RichText\(\s*textAlign:\s*TextAlign\.center,\s*text:\s*const TextSpan\(\s*style:\s*TextStyle\(\s*fontSize:\s*21,\s*fontWeight:\s*FontWeight\.w900,\s*color:\s*Color\(0xFF17211B\),\s*\),\s*children:\s*\[\s*TextSpan\(text:\s*''Masuk ke ''\),\s*TextSpan\(\s*text:\s*''ONJEK'',\s*style:\s*TextStyle\(color:\s*Color\(0xFF087C43\)\),\s*\),\s*\],\s*\),\s*\),\s*const SizedBox\(height:\s*3\),\s*const Text\(\s*''Masuk untuk melanjutkan ke akun Anda'',\s*style:\s*TextStyle\(\s*fontSize:\s*10,\s*color:\s*Color\(0xFF89928C\),\s*\),\s*\),\s*const SizedBox\(height:\s*12\),'

$replacement = @'

          const SizedBox(height: 2),

          const Text(
            'Masuk ke akun Anda',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: Color(0xFF17211B),
            ),
          ),

          const SizedBox(height: 10),
'@

$newCard = [regex]::Replace($card, $headingPattern, $replacement, 1)

if ($newCard -eq $card) {
    throw "Heading besar 'Masuk ke ONJEK' tidak ditemukan dalam _loginCard(). File tidak diubah."
}

$content = $content.Substring(0, $cardStart) +
           $newCard +
           $content.Substring($cardEnd)

# Fix mojibake copyright if present.
Set-Content -LiteralPath $path -Value $content -Encoding UTF8

Write-Host ""
Write-Host "Patch LoginPage berhasil." -ForegroundColor Green
Write-Host "Backup: $backup" -ForegroundColor Cyan
Write-Host ""

flutter analyze
