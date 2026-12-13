# Login shells: the XDG layer of omakub-configs, as environment.d sets it for
# the session; /etc/profile.d scripts of the distribution may reset the lists.
_configs_dir=/usr/share/omakub-configs/xdg
if [ -d "$_configs_dir" ]; then
  case ":${XDG_CONFIG_DIRS:-}:" in
    *":$_configs_dir/config:"*) ;;
    *) XDG_CONFIG_DIRS="$_configs_dir/config:${XDG_CONFIG_DIRS:-/etc/xdg}" ;;
  esac
  case ":${XDG_DATA_DIRS:-}:" in
    *":$_configs_dir/data:"*) ;;
    *) XDG_DATA_DIRS="$_configs_dir/data:${XDG_DATA_DIRS:-/usr/local/share:/usr/share}" ;;
  esac
  export XDG_CONFIG_DIRS XDG_DATA_DIRS
fi
unset _configs_dir
