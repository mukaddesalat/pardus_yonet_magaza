#!/usr/bin/env bash
# ==============================================================================
# Lab Kaptanı — Pardus 23 Edu Oyunlarını Listele ve Kaldır
# Pardus 23 Edu / Debian 12 uyumlu
# ==============================================================================
set -u

SADECE_LISTELE="${PSY_P_sadece_listele:-1}"
EGITSEL_KORU="${PSY_P_egitsel_oyunlari_koru:-1}"
HARIC_TUT_HAM="${PSY_P_haric_tut:-}"
ARTIKLARI_TEMIZLE="${PSY_P_artiklari_temizle:-1}"

HOSTNAME_VAL=$(hostname 2>/dev/null || cat /etc/hostname 2>/dev/null || echo "Bilinmiyor")
IP_VAL=$(hostname -I 2>/dev/null | awk '{print $1}' || true)

echo "=================================================="
echo "  PARDUS 23 EDU OYUN TARAMA VE KALDIRMA ARACI"
echo "  Bilgisayar : $HOSTNAME_VAL (${IP_VAL:-IP yok})"
echo "  Tarih      : $(date '+%Y-%m-%d %H:%M:%S')"
if [ "$SADECE_LISTELE" = "1" ]; then
  echo "  Mod        : SADECE LİSTELE (Önizleme — değişiklik yapılmaz)"
else
  echo "  Mod        : LİSTELE VE KALDIR"
fi
echo "=================================================="

# ------------------------------------------------------------------------------
# Koruma Listeleri ve Yardımcılar
# ------------------------------------------------------------------------------
sistem_veya_ders_korumali_mi() {
  local pkg="$1"
  case "$pkg" in
    pardus-*|task-*|xfce4*|gnome-core|gnome-shell*|gnome-session*|gnome-control-center*|\
    gnome-settings-daemon*|gnome-terminal*|nautilus*|thunar*|lightdm*|gdm3|sddm|\
    xorg*|xserver-*|wayland*|veyon*|openssh*|network-manager*|systemd*|linux-*|grub*|\
    dpkg*|apt*|sudo|bash|coreutils|python3*|libreoffice*|firefox*|chromium*|google-chrome*|\
    vlc*|gimp*|inkscape*|audacity*|blender*|godot*|thonny*|codeblocks*|mu-editor*|mblock*|\
    scratch*|geogebra*|stellarium*|tuxpaint*|kalzium*|kgeography*|kbruch*|kalgebra*|kig*|\
    ktouch*|klavaro*|marble*|kstars*|step*|wine*|lib*)
      return 0
      ;;
  esac
  return 1
}

egitsel_oyun_mu() {
  local pkg="$1"
  case "$pkg" in
    gcompris|gcompris-qt|gcompris-qt-data|gbrainy|tuxmath|tuxmath-data|\
    tuxtype|tuxtype-data|childsplay|childsplay-*|ktuberling|ktuberling-data|\
    blinken|blinken-*|kanagram|kanagram-*|khangman|khangman-*|\
    ri-li|ri-li-data|gamine|gamine-data|lmemory)
      return 0
      ;;
  esac
  return 1
}

egitsel_flatpak_mi() {
  local fid="$1"
  case "$fid" in
    org.kde.gcompris|org.gnome.gbrainy|com.tux4kids.tuxmath|com.tux4kids.tuxtype|\
    org.tuxpaint.Tuxpaint|edu.mit.Scratch|org.geogebra.GeoGebra|org.stellarium.Stellarium)
      return 0
      ;;
  esac
  return 1
}

declare -A HARIC_HARITA=()
if [ -n "$HARIC_TUT_HAM" ]; then
  TEMIZ_HARIC=$(printf "%s" "$HARIC_TUT_HAM" | tr ',;' '  ')
  for token in $TEMIZ_HARIC; do
    token_lc=$(printf "%s" "$token" | tr '[:upper:]' '[:lower:]')
    [ -n "$token_lc" ] && HARIC_HARITA["$token_lc"]=1
  done
fi

# ------------------------------------------------------------------------------
# Katman 1: Kurulu tüm APT paketlerini tek sorguda önbelleğe al + Section:games
# ------------------------------------------------------------------------------
declare -A KURULU_BOLUM=()
declare -A KURULU_SURUM=()
declare -A KURULU_BOYUT=()
declare -A ADAY_APT_HARITA=()
declare -A TESPIT_KAYNAGI=()

echo "[*] Kurulu APT paketleri ve oyun bölümleri taranıyor..."
while IFS=$'\t' read -r pkg sec ver size status; do
  [ -n "$pkg" ] || continue
  [ "$status" = "install ok installed" ] || continue
  KURULU_BOLUM["$pkg"]="$sec"
  KURULU_SURUM["$pkg"]="$ver"
  KURULU_BOYUT["$pkg"]="${size:-0}"
  if [[ "$sec" =~ (^|/)games$ ]]; then
    ADAY_APT_HARITA["$pkg"]=1
    TESPIT_KAYNAGI["$pkg"]="APT Section:$sec"
  fi
done < <(dpkg-query -W -f='${Package}\t${Section}\t${Version}\t${Installed-Size}\t${Status}\n' 2>/dev/null || true)

# ------------------------------------------------------------------------------
# Katman 2: .desktop dosyalarından Categories=...Game... taraması -> dpkg -S
# ------------------------------------------------------------------------------
declare -A DESKTOP_ESLESEN=()
echo "[*] Masaüstü uygulama tanımları (.desktop Categories=Game) taranıyor..."
for appdir in /usr/share/applications /usr/local/share/applications; do
  [ -d "$appdir" ] || continue
  while IFS= read -r -d '' dfile; do
    if grep -qiE '^Categories=.*(^|;)(Game|ArcadeGame|BoardGame|CardGame|LogicGame|StrategyGame|ActionGame|AdventureGame|SimulationGame|SportsGame|KidsGame|RolePlaying|BlocksGame)(;|$)' "$dfile" 2>/dev/null; then
      DESKTOP_ESLESEN["$(basename "$dfile")"]="$dfile"
      owner=$(dpkg -S "$dfile" 2>/dev/null | head -n1 | cut -d: -f1 | tr -d ' ' || true)
      if [ -n "$owner" ] && [ -n "${KURULU_SURUM[$owner]+x}" ]; then
        ADAY_APT_HARITA["$owner"]=1
        if [ -z "${TESPIT_KAYNAGI[$owner]+x}" ]; then
          TESPIT_KAYNAGI["$owner"]=".desktop ($(basename "$dfile"))"
        fi
      fi
    fi
  done < <(find "$appdir" -maxdepth 2 -type f -name '*.desktop' -print0 2>/dev/null || true)
done

# ------------------------------------------------------------------------------
# Katman 3: Bilinen Pardus 23 Edu / GNOME / KDE / Linux oyun paketleri
# ------------------------------------------------------------------------------
BILINEN_OYUNLAR=(
  aisleriot five-or-more four-in-a-row gnome-2048 gnome-chess gnome-klotski
  gnome-mahjongg gnome-mines gnome-nibbles gnome-robots gnome-sudoku
  gnome-taquin gnome-tetravex hitori iagno lightsoff quadrapassel swell-foop
  tali gnome-games
  bovo granatier kajongg kapman katomic kblackbox kblocks kbounce kbreakout
  kdiamond kgoldrunner kiriki kjumpingcube klickety klines kmahjongg kmines
  knavalbattle knetwalk knights kolf konquest kpat kreversi kshisen ksirk
  ksnakeduel kspaceduel ksudoku ktetris kubrick lskat palapeli picmi kdegames
  supertux supertuxkart frozen-bubble extremetuxracer pingus hedgewars
  neverball neverputt xmoto minetest luanti 0ad wesnoth freeciv chromium-bsu
  teeworlds openarena sgt-puzzles bsdgames pysolfc pychess ace-of-penguins
  armagetronad astromenace barrage blobwars brutalchess cgoban connectagram
  crack-attack dreamchess eboard endless-sky enigma fifteenpuzzle flare-game
  freedroidrpg gweled hex-a-hop kobodeluxe lbreakout2 ltris lugaru mirrormagic
  numptyphysics openclonk openttd pathological pioneers pokerth powermanga
  prboom-plus raincat scorched3d solarwolf supertransball2 torcs trigger-rally
  tuxfootball tuxpuck warmux warzone2100 xonotic steam steam-installer lutris
  gcompris gcompris-qt gbrainy tuxmath tuxtype ktuberling blinken kanagram
  khangman childsplay ri-li gamine lmemory
)

for pkg in "${BILINEN_OYUNLAR[@]}"; do
  if [ -n "${KURULU_SURUM[$pkg]+x}" ] && [ -z "${ADAY_APT_HARITA[$pkg]+x}" ]; then
    ADAY_APT_HARITA["$pkg"]=1
    TESPIT_KAYNAGI["$pkg"]="Pardus/Debian Oyun Listesi"
  fi
done

# ------------------------------------------------------------------------------
# Katman 4: Flatpak ve Snap oyunlarını tara
# ------------------------------------------------------------------------------
FLATPAK_OYUNLAR=()
FLATPAK_KORUNAN=()
if command -v flatpak >/dev/null 2>&1; then
  declare -A FLAT_ADAY=()
  for fdir in /var/lib/flatpak/exports/share/applications /home/*/.local/share/flatpak/exports/share/applications; do
    [ -d "$fdir" ] || continue
    while IFS= read -r -d '' dfile; do
      if grep -qiE '^Categories=.*(^|;)(Game|ArcadeGame|BoardGame|CardGame|LogicGame|StrategyGame|ActionGame|AdventureGame|SimulationGame|SportsGame|KidsGame)(;|$)' "$dfile" 2>/dev/null; then
        fid=$(basename "$dfile" .desktop)
        FLAT_ADAY["$fid"]=1
      fi
    done < <(find "$fdir" -maxdepth 1 -type f -name '*.desktop' -print0 2>/dev/null || true)
  done

  while IFS=$'\t' read -r app_id app_name; do
    [ -n "$app_id" ] || continue
    if [ -n "${FLAT_ADAY[$app_id]+x}" ]; then
      if [ -n "${HARIC_HARITA[${app_id,,}]+x}" ]; then
        FLATPAK_KORUNAN+=("$app_id [HARİÇ TUTULDU]")
      elif [ "$EGITSEL_KORU" = "1" ] && egitsel_flatpak_mi "$app_id"; then
        FLATPAK_KORUNAN+=("$app_id ($app_name) [KORUNAN EĞİTSEL]")
      else
        FLATPAK_OYUNLAR+=("$app_id")
      fi
    fi
  done < <(flatpak list --app --columns=application,name 2>/dev/null || true)
fi

SNAP_OYUNLAR=()
SNAP_KORUNAN=()
if command -v snap >/dev/null 2>&1; then
  declare -A SNAP_ADAY=()
  if [ -d /var/lib/snapd/desktop/applications ]; then
    while IFS= read -r -d '' dfile; do
      if grep -qiE '^Categories=.*(^|;)(Game|ArcadeGame|BoardGame|CardGame|LogicGame|StrategyGame|ActionGame|SimulationGame|SportsGame|KidsGame)(;|$)' "$dfile" 2>/dev/null; then
        sname=$(basename "$dfile" .desktop | cut -d_ -f1)
        [ -n "$sname" ] && SNAP_ADAY["$sname"]=1
      fi
    done < <(find /var/lib/snapd/desktop/applications -maxdepth 1 -type f -name '*.desktop' -print0 2>/dev/null || true)
  fi
  if [ ${#SNAP_ADAY[@]} -gt 0 ]; then
    for sname in "${!SNAP_ADAY[@]}"; do
      if snap list "$sname" >/dev/null 2>&1; then
        if [ -n "${HARIC_HARITA[$sname]+x}" ]; then
          SNAP_KORUNAN+=("$sname [HARİÇ TUTULDU]")
        else
          SNAP_OYUNLAR+=("$sname")
        fi
      fi
    done
  fi
fi

# ------------------------------------------------------------------------------
# Aday APT Paketlerini Sınıflandır (Kaldırılacak vs Korunan)
# ------------------------------------------------------------------------------
KALDIRILACAK_APT=()
KORUNAN_APT=()

if [ ${#ADAY_APT_HARITA[@]} -gt 0 ]; then
  for pkg in $(printf "%s\n" "${!ADAY_APT_HARITA[@]}" | sort); do
    if sistem_veya_ders_korumali_mi "$pkg"; then
      continue
    fi
    if [ -n "${HARIC_HARITA[$pkg]+x}" ]; then
      KORUNAN_APT+=("$pkg [HARİÇ TUTULDU]")
      continue
    fi
    if [ "$EGITSEL_KORU" = "1" ] && egitsel_oyun_mu "$pkg"; then
      KORUNAN_APT+=("$pkg [KORUNAN EĞİTSEL]")
      continue
    fi
    KALDIRILACAK_APT+=("$pkg")
  done
fi

# Kullanıcı masaüstlerindeki oyun kısayollarını tara
MASAUSTU_OYUN_KISAYOLLARI=()
for UDIR in /home/*; do
  [ -d "$UDIR" ] || continue
  for ddir in "$UDIR/Masaüstü" "$UDIR/Desktop"; do
    [ -d "$ddir" ] || continue
    while IFS= read -r -d '' kfile; do
      bname=$(basename "$kfile")
      if [ -n "${DESKTOP_ESLESEN[$bname]+x}" ] || grep -qiE '^Categories=.*(^|;)(Game|ArcadeGame|BoardGame|CardGame|LogicGame|StrategyGame)(;|$)' "$kfile" 2>/dev/null; then
        MASAUSTU_OYUN_KISAYOLLARI+=("$kfile")
      fi
    done < <(find "$ddir" -maxdepth 1 -type f -name '*.desktop' -print0 2>/dev/null || true)
  done
done

# ------------------------------------------------------------------------------
# Raporu Yazdır
# ------------------------------------------------------------------------------
TOPLAM_KALDIRILACAK=$(( ${#KALDIRILACAK_APT[@]} + ${#FLATPAK_OYUNLAR[@]} + ${#SNAP_OYUNLAR[@]} ))

echo ""
echo "--- TESPİT EDİLEN KURULU OYUNLAR ---"
if [ ${#KALDIRILACAK_APT[@]} -gt 0 ]; then
  echo "APT Oyun Paketleri (${#KALDIRILACAK_APT[@]} adet):"
  TOPLAM_KB=0
  for pkg in "${KALDIRILACAK_APT[@]}"; do
    ver="${KURULU_SURUM[$pkg]:-?}"
    kb="${KURULU_BOYUT[$pkg]:-0}"
    src="${TESPIT_KAYNAGI[$pkg]:-APT}"
    [[ "$kb" =~ ^[0-9]+$ ]] && TOPLAM_KB=$((TOPLAM_KB + kb))
    printf "  - %-28s %-20s %6s KB  [%s]\n" "$pkg" "$ver" "$kb" "$src"
  done
  echo "  Tahmini APT oyun boyutu: $((TOPLAM_KB / 1024)) MB ($TOPLAM_KB KB)"
else
  echo "APT Oyun Paketleri: Bulunamadı."
fi

if [ ${#FLATPAK_OYUNLAR[@]} -gt 0 ]; then
  echo ""
  echo "Flatpak Oyunları (${#FLATPAK_OYUNLAR[@]} adet):"
  for fid in "${FLATPAK_OYUNLAR[@]}"; do
    echo "  - $fid"
  done
fi

if [ ${#SNAP_OYUNLAR[@]} -gt 0 ]; then
  echo ""
  echo "Snap Oyunları (${#SNAP_OYUNLAR[@]} adet):"
  for sn in "${SNAP_OYUNLAR[@]}"; do
    echo "  - $sn"
  done
fi

if [ ${#KORUNAN_APT[@]} -gt 0 ] || [ ${#FLATPAK_KORUNAN[@]} -gt 0 ] || [ ${#SNAP_KORUNAN[@]} -gt 0 ]; then
  echo ""
  echo "--- KORUNAN / HARİÇ TUTULAN OYUNLAR ---"
  for k in "${KORUNAN_APT[@]}" "${FLATPAK_KORUNAN[@]}" "${SNAP_KORUNAN[@]}"; do
    echo "  * $k"
  done
fi

if [ ${#MASAUSTU_OYUN_KISAYOLLARI[@]} -gt 0 ]; then
  echo ""
  echo "--- MASAÜSTÜ OYUN KISAYOLLARI (${#MASAUSTU_OYUN_KISAYOLLARI[@]} adet) ---"
  for kfile in "${MASAUSTU_OYUN_KISAYOLLARI[@]}"; do
    echo "  - $kfile"
  done
fi

echo "=================================================="

# ------------------------------------------------------------------------------
# Sadece Listeleme Moduysa Değişiklik Yapmadan Çık
# ------------------------------------------------------------------------------
if [ "$SADECE_LISTELE" = "1" ]; then
  echo "::psy:bilgi=Önizleme: $TOPLAM_KALDIRILACAK oyun paketi tespit edildi (kaldırma yapılmadı)."
  echo "::psy:sonuc=ok"
  echo "BİLGİ: Önizleme tamamlandı. Kaldırmak için 'Sadece kurulu oyunları listele' seçeneğini kapatıp tekrar çalıştırın."
  exit 0
fi

if [ "$TOPLAM_KALDIRILACAK" -eq 0 ] && [ ${#MASAUSTU_OYUN_KISAYOLLARI[@]} -eq 0 ]; then
  echo "::psy:bilgi=Kaldırılacak kurulu oyun bulunamadı."
  echo "::psy:sonuc=ok"
  echo "OK: Sistemde kaldırılacak oyun tespit edilmedi."
  exit 0
fi

# ------------------------------------------------------------------------------
# Kaldırma Modu: Açık Oyun Süreçlerini Kapat & Güvenlik Simülasyonu
# ------------------------------------------------------------------------------
echo "[*] Kaldırma işlemi başlatılıyor..."
echo "::psy:bilgi=$TOPLAM_KALDIRILACAK oyun kaldırılıyor..."

KALDIRILAN_SAYI=0
ATLANAN_APT=()

if [ ${#KALDIRILACAK_APT[@]} -gt 0 ]; then
  # Açık süreçleri güvenli sonlandır (betiğin kendini öldürmemek için -x)
  for pkg in "${KALDIRILACAK_APT[@]}"; do
    while IFS= read -r binpath; do
      [ -x "$binpath" ] || continue
      bname=$(basename "$binpath")
      pkill -x "$bname" 2>/dev/null || true
    done < <(dpkg -L "$pkg" 2>/dev/null | grep -E '^/usr/(games|bin)/' || true)
  done

  KRITIK_DESK_REGEX='^(pardus-.*desktop|pardus-edu|task-.*desktop|xfce4-session|xfce4-panel|gnome-shell|gnome-session|gnome-core|lightdm|gdm3|sddm|xorg|veyon|network-manager|openssh-server|systemd)$'

  GUVENLI_APT=()

  SIM_TOPLU=$(LC_ALL=C apt-get -s purge "${KALDIRILACAK_APT[@]}" 2>/dev/null || true)
  if echo "$SIM_TOPLU" | awk '/^Remv /{print $2}' | grep -Eq "$KRITIK_DESK_REGEX"; then
    echo "[!] Toplu simülasyonda kritik masaüstü bağımlılığı tespit edildi; paketler tek tek doğrulanıyor..."
    for pkg in "${KALDIRILACAK_APT[@]}"; do
      SIM_TEK=$(LC_ALL=C apt-get -s purge "$pkg" 2>/dev/null || true)
      if echo "$SIM_TEK" | awk '/^Remv /{print $2}' | grep -Eq "$KRITIK_DESK_REGEX"; then
        ATLANAN_APT+=("$pkg")
      else
        GUVENLI_APT+=("$pkg")
      fi
    done
  else
    GUVENLI_APT=("${KALDIRILACAK_APT[@]}")
  fi

  if [ ${#ATLANAN_APT[@]} -gt 0 ]; then
    echo "[!] Masaüstü/sistem metapaket bağımlılığı nedeniyle atlananlar: ${ATLANAN_APT[*]}"
  fi

  if [ ${#GUVENLI_APT[@]} -gt 0 ]; then
    echo "[*] APT oyun paketleri kaldırılıyor (${#GUVENLI_APT[@]} adet)..."
    export DEBIAN_FRONTEND=noninteractive
    export NEEDRESTART_MODE=a
    apt-get purge -y "${GUVENLI_APT[@]}" 2>&1 || apt-get remove -y "${GUVENLI_APT[@]}" 2>&1
    KALDIRILAN_SAYI=$((KALDIRILAN_SAYI + ${#GUVENLI_APT[@]}))
    echo "::psy:degisti=paketler"
  fi
fi

for fid in "${FLATPAK_OYUNLAR[@]}"; do
  echo "[*] Flatpak oyunu kaldırılıyor: $fid"
  if flatpak uninstall -y --noninteractive "$fid" 2>&1; then
    KALDIRILAN_SAYI=$((KALDIRILAN_SAYI + 1))
  fi
done

for sn in "${SNAP_OYUNLAR[@]}"; do
  echo "[*] Snap oyunu kaldırılıyor: $sn"
  if snap remove "$sn" 2>&1; then
    KALDIRILAN_SAYI=$((KALDIRILAN_SAYI + 1))
  fi
done

# ------------------------------------------------------------------------------
# Artık Temizliği (Masaüstü kısayolları, kullanıcı kayıtları, güvenli autoremove)
# ------------------------------------------------------------------------------
if [ "$ARTIKLARI_TEMIZLE" = "1" ]; then
  echo "[*] Masaüstü oyun kısayolları ve kullanıcı oyun artıkları temizleniyor..."
  for kfile in "${MASAUSTU_OYUN_KISAYOLLARI[@]}"; do
    # Korunan eğitsel oyun kısayollarını koru
    bname=$(basename "$kfile" .desktop)
    [ -n "$bname" ] || continue
    if [ "$EGITSEL_KORU" = "1" ] && (egitsel_oyun_mu "$bname" || egitsel_flatpak_mi "$bname"); then
      continue
    fi
    if [ -n "${HARIC_HARITA[${bname,,}]+x}" ]; then
      continue
    fi
    rm -f "$kfile" 2>/dev/null || true
  done

  # Kaldırılan bilinen oyunların kullanıcı veri/önbellek dizinlerini temizle
  if [ ${#KALDIRILACAK_APT[@]} -gt 0 ]; then
    for UDIR in /home/*; do
      [ -d "$UDIR" ] || continue
      for pkg in "${KALDIRILACAK_APT[@]}"; do
        case "$pkg" in
          supertuxkart) rm -rf "$UDIR/.local/share/supertuxkart" "$UDIR/.config/supertuxkart" 2>/dev/null || true ;;
          supertux)     rm -rf "$UDIR/.local/share/supertux2" 2>/dev/null || true ;;
          minetest|luanti) rm -rf "$UDIR/.minetest" "$UDIR/.local/share/luanti" 2>/dev/null || true ;;
          0ad)          rm -rf "$UDIR/.local/share/0ad" "$UDIR/.config/0ad" 2>/dev/null || true ;;
          hedgewars)    rm -rf "$UDIR/.hedgewars" 2>/dev/null || true ;;
          xmoto)        rm -rf "$UDIR/.local/share/xmoto" "$UDIR/.config/xmoto" 2>/dev/null || true ;;
          frozen-bubble) rm -rf "$UDIR/.fbhighscores" "$UDIR/.frozen-bubble" 2>/dev/null || true ;;
        esac
      done
    done
  fi

  # Güvenli autoremove kontrolü
  KRITIK_DESK_REGEX='^(pardus-.*desktop|pardus-edu|task-.*desktop|xfce4-session|xfce4-panel|gnome-shell|gnome-session|gnome-core|lightdm|gdm3|sddm|xorg|veyon|network-manager|openssh-server|systemd)$'
  SIM_AUTO=$(LC_ALL=C apt-get -s autoremove --purge 2>/dev/null || true)
  if ! echo "$SIM_AUTO" | awk '/^Remv /{print $2}' | grep -Eq "$KRITIK_DESK_REGEX"; then
    export DEBIAN_FRONTEND=noninteractive
    apt-get autoremove --purge -y 2>&1 || true
  else
    echo "[!] autoremove kritik sistem paketine dokunacağı için atlandı."
  fi
fi

echo "::psy:sonuc=ok"
if [ ${#ATLANAN_APT[@]} -gt 0 ]; then
  echo "BAŞARILI: $KALDIRILAN_SAYI oyun kaldırıldı (${#ATLANAN_APT[@]} paket masaüstü bağımlılığı nedeniyle atlandı)."
else
  echo "BAŞARILI: $KALDIRILAN_SAYI oyun tespit edildi ve sistemden kaldırıldı."
fi
