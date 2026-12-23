# Tizen GNU/Linux compatibility profile defaults
case ":$PATH:" in
    *:/usr/local/bin:*) ;;
    *) export PATH="/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin:$PATH" ;;
esac
case ":$PATH:" in
    *:/usr/sbin:*) ;;
    *) export PATH="/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin:$PATH" ;;
esac

export LANG="${LANG:-C.UTF-8}"
export TZ="${TZ:-UTC}"
if [ -t 0 ] && [ -z "${TERM:-}" ]; then
    export TERM=linux
fi
