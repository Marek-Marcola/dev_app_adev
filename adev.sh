#!/bin/bash
#
# Application development lifecycle management.

VERSION_BIN="261231"

SN="${0##*/}"
ID="[${SN%.sh}]"

: ${OSN:=""}
: ${OSA:=""}
: ${OSC:=""}
: ${OSE:=""}

PATH=/usr/local/bin:/usr/sbin:$PATH

ARCH=0
ARCH_DIR="/tmp"
INSTALL_RSYNC=0
INSTALL_RSYNC_HL="$(hostname -s)"
INSTALL_ANPB=0
INSTALL_ANPB_HP="adev"
VERSION=0
STAGE_LIST=0
BACKUP=0
BACKUP_LIST=0
DEBUG=""
LINK=0
LINK_CLEAN=0
PLIST=0
PLIST_RE=""
PSHOW=0
PSHOW_RE=""
PTASK_LIST=0
PTASK=0
PTASK_RE=""
ELIST=0
ELIST_RE=""
ESHOW=0
EEDIT=0
TINIT=0
TPULL=0
TUNPACK=0
TPATCH=0
TCONFIGURE=0
TBUILD=0
TINSTALL=0
TVERIFY=0
TMISC=0
TSAVE=0
TPUSH=0
EVAL=0
HELP=0
: ${QUIET:=0}

ARGC=$#
declare -a DOCS
declare -a OPTS

declare -a TASK_LIST
declare -A TASK_FUNC
TASK_LIST=(init P u z c b i m v s p)
TASK_FUNC[init]=do_init
TASK_FUNC[P]=do_pull
TASK_FUNC[u]=do_unpack
TASK_FUNC[z]=do_patch
TASK_FUNC[c]=do_configure
TASK_FUNC[b]=do_build
TASK_FUNC[i]=do_install
TASK_FUNC[m]=do_misc
TASK_FUNC[v]=do_verify
TASK_FUNC[s]=do_save
TASK_FUNC[p]=do_push

declare -a TASKS
declare -a PROCS

s=0

: ${A:=${SN%.sh}}
: ${APN:=$(echo $A|cut -d- -f2)}
: ${API:=$(echo $A|cut -d- -f3-)}
: ${EDIR:="/usr/local/etc/adev.d"}
: ${PDIR:="/usr/local/etc/adev.d/procs"}
: ${TDIR:="/usr/local/etc/adev.d/tasks"}
: ${LDIR:="/usr/local/bin/alias-adev"}
: ${DDIR:="/var/backup/adev"}
: ${COMM:=$(readlink -f ${BASH_SOURCE})}

: ${EDIRP:="$HOME/.adev.d"}
: ${PDIRP:="$HOME/.adev.d/procs"}
: ${TDIRP:="$HOME/.adev.d/tasks"}
: ${LDIRP:="$HOME/.alias-adev"}

if [[ -z $OSN ]]; then
  if [[ -f /etc/debian_version ]]; then
    OSV=$(cat /etc/debian_version)
    if expr "$OSV" : kali > /dev/null; then
      OSN=kali
    else
      OSN=debian$(echo $OSV|awk -F. '{print $1}')
    fi
  elif [[ -f /etc/centos-release ]]; then
    OSV=$(cat /etc/centos-release)
    OSN=centos$(echo $OSV|awk '{print $4}'|awk -F. '{print $1}')
  elif [[ -f /etc/rocky-release ]]; then
    OSV=$(cat /etc/rocky-release)
    OSN=rocky$(echo $OSV|awk '{print $4}'|awk -F. '{print $1}')
  elif [[ -f /etc/redhat-release ]]; then
    OSV=$(cat /etc/redhat-release)
    OSN=rhel$(echo $OSV|awk '{print $4}'|awk -F. '{print $1}')
  fi
fi

if [[ -z $OSA ]]; then
  OSA=$(uname -m)
fi

if [[ -z $OSE ]]; then
  if [[ -n $KUBERNETES_SERVICE_HOST ]]; then
    OSE=k8s
  elif [[ -f /.dockerenv ]]; then
    OSE=docker
  elif [[ -f /run/.containerenv ]]; then
    OSE=podman
  fi
fi

while [ $# -gt 0 ]; do
  case $1 in
    --ver*|-ver*)
      VERSION=1
      shift
      ;;
    --arch*|-arch*)
      ARCH=1
      [[ -n "$2" && ${2:0:1} != "-" ]] && ARCH_DIR="$2" && shift
      shift
      ;;
    --inst*|-inst*)
      INSTALL_RSYNC=1
      [[ -n "$2" && ${2:0:1} != "-" ]] && INSTALL_RSYNC_HL="$2" && shift
      shift
      ;;
    --anpb|-anpb)
      INSTALL_ANPB=1
      [[ -n "$2" && ${2:0:1} != "-" ]] && INSTALL_ANPB_HP="$2" && shift
      shift
      ;;
    --stage|-stage)
      STAGE_LIST=1
      shift
      ;;
    -B)
      BACKUP=1
      BACKUP_LIST=1
      shift
      ;;
    -Bl)
      BACKUP_LIST=1
      shift
      ;;
    -g)
      DEBUG=1
      shift
      ;;
    -A)
      A="$2"
      APN=$(echo $A|cut -d- -f2)
      API=$(echo $A|cut -d- -f3-)
      ID="[$A]"
      shift; shift
      ;;
    -Ld)
      LDIR="$2"
      shift; shift
      ;;
    -Lc)
      LINK_CLEAN=1
      QUIET=1
      shift
      ;;
    -L)
      LINK=1
      QUIET=1
      shift
      ;;
    -x)
      EVAL=1
      shift
      ;;
    -ed)
      EDIR="$2"
      shift; shift
      ;;
    -el)
      ELIST=1
      [[ ${2:0:1} != "-" ]] && ELIST_RE="$2" && shift
      QUIET=1
      shift
      ;;
    -es)
      ESHOW=1
      ESHOW_RE="$2"
      QUIET=1
      shift; shift
      ;;
    -E)
      EEDIT=1
      shift
      ;;
    -pl)
      PLIST=1
      [[ ${2:0:1} != "-" ]] && PLIST_RE="$2" && shift
      QUIET=1
      shift
      ;;
    -ps)
      PSHOW=1
      [[ ${2:0:1} != "-" ]] && PSHOW_RE="$2" && shift
      QUIET=1
      shift
      ;;
    -pt)
      PTASK_LIST=1
      QUIET=1
      shift
      ;;
    -pts)
      PTASK=1
      QUIET=1
      shift
      ;;
    -init)
      TINIT=1
      shift
      ;;
    -init=)
      PTASK=1
      PTASK_RE=init
      QUIET=1
      shift
      ;;
    -P)
      TPULL=1
      shift
      ;;
    -P=)
      PTASK=1
      PTASK_RE=P
      QUIET=1
      shift
      ;;
    -P+)
      TINIT=1
      TPULL=1
      shift
      ;;
    -u)
      TUNPACK=1
      shift
      ;;
    -u=)
      PTASK=1
      PTASK_RE=u
      QUIET=1
      shift
      ;;
    -u+)
      TINIT=1
      TPULL=1
      TUNPACK=1
      shift
      ;;
    -z)
      TPATCH=1
      shift
      ;;
    -z=)
      PTASK=1
      PTASK_RE=z
      QUIET=1
      shift
      ;;
    -z+)
      TINIT=1
      TPULL=1
      TUNPACK=1
      TPATCH=1
      shift
      ;;
    -c)
      TCONFIGURE=1
      shift
      ;;
    -c=)
      PTASK=1
      PTASK_RE=c
      QUIET=1
      shift
      ;;
    -c+)
      TINIT=1
      TPULL=1
      TUNPACK=1
      TPATCH=1
      TCONFIGURE=1
      shift
      ;;
    -b)
      TBUILD=1
      shift
      ;;
    -b=)
      PTASK=1
      PTASK_RE=b
      QUIET=1
      shift
      ;;
    -b+)
      TINIT=1
      TPULL=1
      TUNPACK=1
      TPATCH=1
      TCONFIGURE=1
      TBUILD=1
      shift
      ;;
    -i)
      TINSTALL=1
      shift
      ;;
    -i=)
      PTASK=1
      PTASK_RE=i
      QUIET=1
      shift
      ;;
    -i+)
      TINIT=1
      TPULL=1
      TUNPACK=1
      TPATCH=1
      TCONFIGURE=1
      TBUILD=1
      TINSTALL=1
      shift
      ;;
    -m)
      TMISC=1
      shift
      ;;
    -m=)
      PTASK=1
      PTASK_RE=m
      QUIET=1
      shift
      ;;
    -m+)
      TINIT=1
      TPULL=1
      TUNPACK=1
      TPATCH=1
      TCONFIGURE=1
      TBUILD=1
      TINSTALL=1
      TMISC=1
      shift
      ;;
    -v)
      TVERIFY=1
      shift
      ;;
    -v=)
      PTASK=1
      PTASK_RE=v
      QUIET=1
      shift
      ;;
    -v+)
      TINIT=1
      TPULL=1
      TUNPACK=1
      TPATCH=1
      TCONFIGURE=1
      TBUILD=1
      TINSTALL=1
      TMISC=1
      TVERIFY=1
      shift
      ;;
    -s)
      TSAVE=1
      shift
      ;;
    -s=)
      PTASK=1
      PTASK_RE=s
      QUIET=1
      shift
      ;;
    -s+)
      TINIT=1
      TPULL=1
      TUNPACK=1
      TPATCH=1
      TCONFIGURE=1
      TBUILD=1
      TINSTALL=1
      TMISC=1
      TVERIFY=1
      TSAVE=1
      shift
      ;;
    -p)
      TPUSH=1
      shift
      ;;
    -p=)
      PTASK=1
      PTASK_RE=p
      QUIET=1
      shift
      ;;
    -p+)
      TINIT=1
      TPULL=1
      TUNPACK=1
      TPATCH=1
      TCONFIGURE=1
      TBUILD=1
      TINSTALL=1
      TMISC=1
      TVERIFY=1
      TSAVE=1
      TPUSH=1
      shift
      ;;
    -V)
      V="$2"
      shift; shift
      ;;
    -h|-help|--help)
      HELP=1
      shift
      ;;
    -q)
      QUIET=1
      shift
      ;;
    --)
      shift
      for i in $*; do
        OPTS+=("$i")
      done
      break
      ;;
    *)
      OPTS+=("$1")
      shift
      ;;
  esac
done

if (( ARGC == 0 )) && [[ "$A" == "adev" ]]; then
  ELIST=1
  QUIET=1
fi

if (( ARGC == 1 )) && [[ "$A" == "adev" ]]; then
  if [[ -n "${OPTS[0]}" ]]; then
    ELIST=1
    ELIST_RE=${OPTS[0]}
    QUIET=1
  fi
fi

#
# stage: HELP
#
if (( HELP == 1 )); then
  echo "Application development tools."
  echo ""
  echo "$SN -ver                      # version"
  echo "$SN -arch [dir]               # archive"
  echo "$SN -inst [host_list]    [-x] # install with rsync"
  echo "$SN -anpb [host_pattern] [-x] # install with ansible"
  echo "$SN -stage                    # stage list"
  echo ""
  echo "$SN -B                        # backup"
  echo "$SN -Bl                       # backup list"
  echo ""
  echo "$SN -Ld dir                   # link directory"
  echo "$SN -Lc [-x]                  # link clean"
  echo "$SN -L  [-x]                  # link alias"
  echo ""
  echo "$SN -pl                       # procedure list"
  echo "$SN -ps [re]                  # procedure show"
  echo "$SN -pt                       # procedure task list"
  echo "$SN -pts                      # procedure task show"
  echo ""
  echo "$SN -init[=]                  # task init"
  echo "$SN -P[+|=]                   # task pull"
  echo "$SN -u[+|=]                   # task unpack"
  echo "$SN -z[+|=]                   # task patch"
  echo "$SN -c[+|=]                   # task configure"
  echo "$SN -b[+|=]                   # task build"
  echo "$SN -i[+|=]                   # task install"
  echo "$SN -m[+|=]                   # task misc"
  echo "$SN -v[+|=]                   # task verify"
  echo "$SN -s[+|=]                   # task save"
  echo "$SN -p[+|=]                   # task push"
  echo ""
  echo "$SN -ed dir                   # env directory"
  echo "$SN -el [re]                  # env list"
  echo "$SN -es [re]                  # env show"
  echo "$SN -E                        # env edit"
  echo ""
  echo "$SN [re]                      # env list"
  echo ""
  echo "opts:"
  echo "  -g   debug"
  echo "  -x   enable run"
  echo "  -V   app version"
  exit 0
fi

#
# stage: CONFIG
#
for f in $EDIR/$A $EDIRP/$A .adev.env $ADEVENV /usr/local/etc/adev.env; do
  if [ -e $f ]; then
    [[ "$EFILE" != "" ]] && EFILE="$EFILE $f" || EFILE="$f"
    . $f
  fi
done

: ${SRC_URI:="http://repo"}
: ${SRC_OPT:="-sSL -f -k"}
: ${DST_URI:="root@repo:"}
: ${DST_OPT:="-q -p"}
: ${D:="/usr/local"}
: ${W:="/tmp"}
: ${M:="etc/modulefiles"}

for r in "${PROCS[@]}"; do
  if [[ -e $PDIR/${r}.env ]]; then
    [[ -z $PFILE ]] && PFILE="$PDIR/${r}.env" || PFILE="$PFILE $PDIR/${r}.env"
    . $PDIR/${r}.env
  fi
done

for r in "${PROCS[@]}"; do
  if [[ -e $PDIRP/${r}.env ]]; then
    [[ -z $PFILE ]] && PFILE="$PDIRP/${r}.env" || PFILE="$PFILE $PDIRP/${r}.env"
    . $PDIRP/${r}.env
  fi
done

for r in "${TASKS[@]}"; do
  if [[ -e $TDIR/${r}.env ]]; then
    [[ -z $TFILE ]] && TFILE="$TDIR/${r}.env" || TFILE="$TFILE $TDIR/${r}.env"
    . $TDIR/${r}.env
  fi
done

for r in "${TASKS[@]}"; do
  if [[ -e $TDIRP/${r}.env ]]; then
    [[ -z $TFILE ]] && TFILE="$TDIRP/${r}.env" || TFILE="$TFILE $TDIRP/${r}.env"
    . $TDIRP/${r}.env
  fi
done

: ${N:=$APN}
: ${T:=$N-$V.tar.gz}
: ${S:=$W/$N-$V}

#
# stage: VERSION
#
if (( VERSION == 1 )); then
  echo "${0##*/}  $VERSION_BIN"
  exit 0
fi

#
# stage: ARCH
#
if (( ARCH == 1 )); then
  (( s != 0 )) && echo; (( ++s ))
  echo "$ID: stage: ARCH (DIR=$ARCH_DIR)"

  if [[ ! -d $ARCH_DIR ]]; then
    echo "$ID: E: arch dir not found: $ARCH_DIR"
    exit 1
  fi

  if [[ ! -f adev.sh ]]; then
    echo "$ID: E: no files to archive"
    exit 1
  fi

  D=adev-$(date "+%y%m%d%H%M")
  F=$ARCH_DIR/$D.tar

  set -x
  tar cf $F --transform "s|^|$D/|" LICENSE README* *.sh
  gzip -f $F
  ls -ogh --time-style=long $F.gz
  { set +x; } 2>/dev/null

  exit 0
fi

#
# stage: INSTALL-RSYNC
#
if (( INSTALL_RSYNC == 1 )); then
  (( s != 0 )) && echo; (( ++s ))
  echo "$ID: stage: INSTALL-RSYNC (EVAL=$EVAL HL=$INSTALL_RSYNC_HL)"

  [[ $EVAL -ne 1 ]] && EVAL_OPT="-n" || EVAL_OPT=""

  PBDIR=/pub/pkb/pb/playbooks/999206-adev/files

  if [[ -f README.md ]] && [[ -f adev.sh ]]; then
    for h in ${INSTALL_RSYNC_HL//,/ }; do
      set -ex
      rsync -ai $EVAL_OPT adev.sh $h:/usr/local/bin
      rsync -ai $EVAL_OPT zlocal-adev.sh $h:/etc/profile.d
      { set +ex; } 2>/dev/null
    done
    if [[ -d $PBDIR ]]; then
      set -ex
      rsync -ai $EVAL_OPT adev.sh $PBDIR
      rsync -ai $EVAL_OPT zlocal-adev.sh $PBDIR
      { set +ex; } 2>/dev/null
    fi
  elif [[ -f $PBDIR/adev.sh ]]; then
    for h in ${INSTALL_RSYNC_HL//,/ }; do
      set -ex
      rsync -ai $EVAL_OPT $PBDIR/adev.sh $h:/usr/local/bin
      rsync -ai $EVAL_OPT $PBDIR/zlocal-adev.sh $h:/etc/profile.d
      { set +ex; } 2>/dev/null
    done
  fi

  if [[ -f README.md ]] && [[ -d procs ]]; then
    for h in ${INSTALL_RSYNC_HL//,/ }; do
      set -ex
      rsync -ai $EVAL_OPT procs/*/*.env $h:$PDIR
      [[ -d tasks ]] && rsync -ai $EVAL_OPT tasks/*.env $h:$TDIR
      { set +ex; } 2>/dev/null
    done
    if [[ -d $PBDIR/procs ]] && [[ -f LICENSE ]]; then
      set -ex
      rsync -ai $EVAL_OPT procs/*/*.env $PBDIR/procs
      [[ -d tasks ]] && rsync -ai $EVAL_OPT tasks/*.env $PBDIR/tasks
      { set +ex; } 2>/dev/null
    fi
  elif [[ -d $PBDIR/procs ]]; then
    for h in ${INSTALL_RSYNC_HL//,/ }; do
      set -ex
      rsync -ai $EVAL_OPT $PBDIR/procs/ $h:$PDIR
      rsync -ai $EVAL_OPT $PBDIR/tasks/ $h:$TDIR
      { set +ex; } 2>/dev/null
    done
  fi

  exit 0
fi

#
# stage: INSTALL-ANPB
#
if (( INSTALL_ANPB == 1 )); then
  (( s != 0 )) && echo; (( ++s ))
  echo "$ID: stage: INSTALL-ANPB (EVAL=$EVAL HP=$INSTALL_ANPB_HP)"

  if [[ ! $(type -t anpb) ]]; then
    echo "$ID: E: command not found: anpb"
    exit 1
  fi

  [[ $EVAL -ne 1 ]] && EVAL_OPT="--check --diff" || EVAL_OPT=""

  set -ex
  anpb adev_install.yml -e h=$INSTALL_ANPB_HP $EVAL_OPT
  { set +ex; } 2>/dev/null

  exit 0
fi

#
# stage: STAGE-LIST
#
if (( STAGE_LIST == 1 )); then
  cat $COMM | grep '^#' | grep 'stage:'
  exit 0
fi

#
# stage: INFO
#
if (( QUIET == 0 )); then
  (( s != 0 )) && echo; (( ++s ))
  echo "$ID: stage: INFO"

  if [[ -n $INFO ]]; then
    echo "info        = $INFO"
  elif [[ -n $N ]]; then
    echo "info        = $N"
  fi

  echo "cwd         = $(pwd -P)"
  echo "OSN         = ${OSN:-[none]}"
  echo "OSA         = ${OSA:-[none]}"
  echo "OSE         = ${OSE:-[none]}"

  if [[ -n $EFILE ]]; then
    echo -n "envs        = "
    for s in $EFILE; do
      echo "$s"
    done | sed '2,$s/^/              /'
  else
    echo "envs        = [none]"
  fi

  if [[ -n $PFILE ]]; then
    echo -n "procs       = "
    for s in $PFILE; do
      echo "$s"
    done | sed '2,$s/^/              /'
  else
    echo "procs       = [none]"
  fi

  if [[ -n $TFILE ]]; then
    echo -n "tasks       = "
    for s in $TFILE; do
      echo "$s"
    done | sed '2,$s/^/              /'
  else
    echo "tasks       = [none]"
  fi

  echo "App         = ${A:-[none]}"
  echo "APN         = ${APN:-[none]}"
  echo "API         = ${API:-[none]}"
  echo "W           = ${W:-[none]}"
  echo "D           = ${D:-[none]}"
  echo "M           = ${M:-[none]}"
  echo "N           = ${N:-[none]}"
  echo "V           = ${V:-[none]}"
  echo "T           = ${T:-[none]}"
  echo "S           = ${S:-[none]}"
  echo "SRC_URI     = ${SRC_URI:-[none]}"
  echo "SRC_OPT     = ${SRC_OPT:-[none]}"
  echo "DST_URI     = ${DST_URI:-[none]}"
  echo "DST_OPT     = ${DST_OPT:-[none]}"
  echo "edir        = ${EDIR:-[none]}"
  echo "edirp       = ${EDIRP:-[none]}"
  echo "ldir        = ${LDIR:-[none]}"
  echo "ldirp       = ${LDIRP:-[none]}"
  echo "comm        = ${COMM:-[none]}"

  if [[ -n $(type -t do_init) ]]; then
    echo "t_init      = do_init"
  else
    echo "t_init      = [none]"
  fi

  if [[ -n $(type -t do_pull) ]]; then
    echo "t_pull      = do_pull"
  else
    echo "t_pull      = [none]"
  fi

  if [[ -n $(type -t do_unpack) ]]; then
    echo "t_unpack    = do_unpack"
  else
    echo "t_unpack    = [none]"
  fi

  if [[ -n $(type -t do_patch) ]]; then
    echo "t_patch     = do_patch"
  else
    echo "t_patch     = [none]"
  fi

  if [[ -n $(type -t do_configure) ]]; then
    echo "t_configure = do_configure"
  else
    echo "t_configure = [none]"
  fi

  if [[ -n $(type -t do_build) ]]; then
    echo "t_build     = do_build"
  else
    echo "t_build     = [none]"
  fi

  if [[ -n $(type -t do_install) ]]; then
    echo "t_install   = do_install"
  else
    echo "t_install   = [none]"
  fi

  if [[ -n $(type -t do_misc) ]]; then
    echo "t_misc      = do_misc"
  else
    echo "t_misc      = [none]"
  fi

  if [[ -n $(type -t do_verify) ]]; then
    echo "t_verify    = do_verify"
  else
    echo "t_verify    = [none]"
  fi

  if [[ -n $(type -t do_save) ]]; then
    echo "t_save      = do_save"
  else
    echo "t_save      = [none]"
  fi

  if [[ -n $(type -t do_push) ]]; then
    echo "t_push      = do_push"
  else
    echo "t_push      = [none]"
  fi

  if [[ -n $OPTS ]]; then
    echo "opts        = ${OPTS[@]}"
  else
    echo "opts        = [none]"
  fi

  if [[ -n $DOCS ]]; then
    echo -n "docs        = "
    for s in "${DOCS[@]}"; do
      echo "$s"
    done | sed '2,$s/^/              /'
  fi
fi

#
# stage: LINK
#
if (( LINK != 0 )); then
  (( s != 0 )) && echo; (( ++s ))
  echo "$ID: stage: LINK (EVAL=$EVAL)"

  if [[ -d $EDIR ]]; then
    if [[ ! -d $LDIR ]]; then
      echo "$ID: E: directory not found: $LDIR"
      exit 1
    fi

    ls $EDIR/ | \
    while read E; do
      if [[ -x $EDIR/$E ]]; then
        continue
      fi
      if grep -q EXEC=1 $EDIR/$E; then
        LSRC=${COMM%.sh}-exec.sh
      else
        LSRC=${COMM}
      fi
      if [[ ! -f $LDIR/$E ]]; then
        if (( EVAL != 0 )); then
          set -ex
          ln -svr $LSRC $LDIR/$E
          { set +ex; } 2>/dev/null
        else
          echo "ln -svr $LSRC $LDIR/$E"
        fi
      else
        echo "# ln -svr $LSRC $LDIR/$E"
      fi
    done
  fi

  if [[ -d $EDIRP ]]; then
    if [[ ! -d $LDIRP ]]; then
      echo "$ID: E: directory not found: $LDIRP"
      exit 1
    fi

    ls $EDIRP/ | \
    while read E; do
      if [[ -x $EDIRP/$E ]]; then
        continue
      fi
      if grep -q EXEC=1 $EDIRP/$E; then
        LSRC=${COMM%.sh}-exec.sh
      else
        LSRC=${COMM}
      fi
      if [[ ! -f $LDIRP/$E ]]; then
        if (( EVAL != 0 )); then
          set -ex
          ln -svr $LSRC $LDIRP/$E
          { set +ex; } 2>/dev/null
        else
          echo "ln -svr $LSRC $LDIRP/$E"
        fi
      else
        echo "# ln -svr $LSRC $LDIRP/$E"
      fi
    done
  fi
fi

#
# stage: LINK-CLEAN
#
if (( LINK_CLEAN != 0 )); then
  (( s != 0 )) && echo; (( ++s ))
  echo "$ID: stage: LINK-CLEAN (EVAL=$EVAL)"

  if [[ -d $EDIR ]]; then
    if [[ ! -d $LDIR ]]; then
      echo "$ID: E: directory not found: $LDIR"
      exit 1
    fi

    ls $LDIR/ | \
    while read L; do
      if [[ ! -f $EDIR/$L ]]; then
        if (( EVAL != 0 )); then
          set -ex
          rm -f $LDIR/$L
          { set +ex; } 2>/dev/null
        else
          echo "rm -f $LDIR/$L"
        fi
      fi
    done
  fi

  if [[ -d $EDIRP ]]; then
    if [[ ! -d $LDIRP ]]; then
      echo "$ID: E: directory not found: $LDIRP"
      exit 1
    fi

    ls $LDIRP/ | \
    while read L; do
      if [[ ! -f $EDIRP/$L ]]; then
        if (( EVAL != 0 )); then
          set -ex
          rm -f $LDIRP/$L
          { set +ex; } 2>/dev/null
        else
          echo "rm -f $LDIRP/$L"
        fi
      fi
    done
  fi
fi

#
# stage: PROCEDURE-LIST
#
if (( PLIST == 1 )); then
  (( s != 0 )) && echo; (( ++s ))
  echo "$ID: stage: PROCEDURE-LIST (re: *$PLIST_RE*)"

  if [[ -d $PDIR ]]; then
    PL="$(echo $PDIR/*$PLIST_RE*)"
  fi
  if [[ -d $EDIRP ]]; then
    PLH="$(echo $PDIRP/*$PLIST_RE*)"
  fi

  (
  echo Procedure T Info
  for f in $PL $PLH; do
    (
    if [[ -f $f ]]; then
      unset INFO
      unset N
      . $f

      if [[ -n $INFO ]]; then
        X=$INFO
      elif [[ -n $N ]]; then
        X=$N
      else
        X="-"
      fi

      if [[ "$f" =~ $PDIR ]]; then
        echo "$(basename $f) s ${X// /__SPACE__}"
      else
        echo "$(basename $f) p ${X// /__SPACE__}"
      fi
    fi
    )
  done
  ) 2>/dev/null | column -t | sed 's/__SPACE__/ /g'

  i=0

  for f in $PL $PLH; do
    if [[ -f $f ]]; then
      (( i++ ))
    fi
  done

  if [[ $i -ne 0 ]]; then
    echo "[$i]"
  fi
fi

#
# stage: PROCEDURE-SHOW
#
if (( PSHOW == 1 )); then
  (( s != 0 )) && echo; (( ++s ))
  echo "$ID: stage: PROCEDURE-SHOW (re: *$PSHOW_RE*)"

  if [[ -n $PFILE ]]; then
    for f in $PFILE; do
      echo "### proc: $f"
      cat $f
      echo
    done
  elif [[ -d $PDIR ]]; then
    cd  $PDIR
    for f in $(ls *$PSHOW_RE* 2>/dev/null); do
      echo "### proc: $f"
      cat $f
      echo
    done
  fi
fi

#
# stage: PROCOCEDURE-TASK-LIST
#
if (( PTASK_LIST != 0 )); then
  (( s != 0 )) && echo; (( ++s ))
  echo "$ID: stage: PROCEDURE-TASK-LIST"

  if [[ -n $PFILE ]]; then
    for f in $PFILE; do
      echo "### proc: $f"
      cat $f | grep -E '^TASK|^do_' | sed 's/{$//'
      echo
    done
  fi
fi

#
# stage: PROCOCEDURE-TASK-SHOW
#
if (( PTASK != 0 )); then
  (( s != 0 )) && echo; (( ++s ))
  echo "$ID: stage: PROCEDURE-TASK-SHOW (re: $PTASK_RE)"

  for t in ${TASK_LIST[*]}; do
    if [[ -z $PTASK_RE ]] || [[ $PTASK_RE == "$t" ]]; then
      if [[ -n $(type -t ${TASK_FUNC[$t]}) ]]; then
        echo
        declare -f ${TASK_FUNC[$t]}
      fi
    fi
  done
fi

#
# stage: ENV-LIST
#
if (( ELIST == 1 )); then
  (( s != 0 )) && echo; (( ++s ))
  echo "$ID: stage: ENV-LIST (re: *$ELIST_RE*)"

  if [[ -d $EDIR ]]; then
    EL="$(echo $EDIR/*$ELIST_RE*)"
  fi
  if [[ -d $EDIRP ]]; then
    ELP="$(echo $EDIRP/*$ELIST_RE*)"
  fi

  (
  echo Env T Procedures Version
  for f in $EL $ELP; do
    (
    if [[ -f $f ]]; then
      . $f

      if [[ -n "$PROCS" ]]; then
        P=$(echo "${PROCS[@]}"|sed 's/ /,/g')
      else
        P="-"
      fi

      [[ -z $V ]] && V="-"

      if [[ "$f" =~ $EDIR ]]; then
        echo "$(basename $f) s $P $V"
      else
        echo "$(basename $f) p $P $V"
      fi
    fi
    )
  done
  ) 2>/dev/null | column -t | sed 's/_S_/ /g'

  i=0

  for f in $EL $ELH; do
    if [ -f $f ]; then
      (( i++ ))
    fi
  done

  if [ $i -ne 0 ]; then
    echo "[$i]"
  fi
fi

#     
# stage: ENV-SHOW
#   
if (( ESHOW == 1 )); then
  (( s != 0 )) && echo; (( ++s ))
  echo "$ID: stage: ENV-SHOW (re: *$ESHOW_RE*)"
    
  if [ "$A" != "adev" -a  "$ESHOW_RE" = "" ]; then
    if [ ! -f $EDIR/$A ]; then
      echo "$ID: E: file not found: $EDIR/$A"
    else
      set -ex
      cat $EDIR/$A
      { set +ex; } 2>/dev/null
    fi
  else
    for f in $( ls $EDIR/*$ESHOW_RE*); do
      if [ -f $f ]; then
        set -ex
        cat $f  2>&1
        { set +ex; } 2>/dev/null
        echo
      fi
    done
  fi
fi

#
# stage: ENV-EDIT
#
if (( EEDIT == 1 )); then
  (( s != 0 )) && echo; (( ++s ))
  echo "$ID: stage: ENV-EDIT"

  RP=$(realpath -s "$0")

  if [[ "$RP" =~ $LDIR ]]; then
    if [ ! -d $EDIR ]; then
      echo "$ID: E: directory not found: $EDIR"
    else
      if [ "$EDITOR" != "" ]; then
        set -ex
        $EDITOR $EDIR/$A
        { set +ex; } 2>/dev/null
      else
        set -ex
        vi $EDIR/$A
        { set +ex; } 2>/dev/null
      fi
    fi
  fi

  if [[ "$RP" =~ $LDIRP ]]; then
    if [ ! -d $EDIRP ]; then
      echo "$ID: E: directory not found: $EDIRP"
    else
      if [ "$EDITOR" != "" ]; then
        set -ex
        $EDITOR $EDIRP/$A
        { set +ex; } 2>/dev/null
      else
        set -ex
        vi $EDIRP/$A
        { set +ex; } 2>/dev/null
      fi
    fi
  fi
fi

#
# stage: TASK-INIT
#
if (( TINIT == 1 )); then
  (( s != 0 )) && echo; (( ++s ))
  echo "$ID: stage: TASK-INIT"

  if [ -n "$(type -t do_init)" ]; then
    set -ex
    cd $W
    do_init
    { set +ex; } 2>/dev/null
  else
    echo "W: task not defined: do_init"
  fi
fi

#
# stage: TASK-PULL
#
if (( TPULL == 1 )); then
  (( s != 0 )) && echo; (( ++s ))
  echo "$ID: stage: TASK-PULL"

  if [ -n "$(type -t do_pull)" ]; then
    set -ex
    cd $W
    do_pull
    { set +ex; } 2>/dev/null
  else
    echo "W: task not defined: do_pull"
  fi
fi

#
# stage: TASK-UNPACK
#
if (( TUNPACK == 1 )); then
  (( s != 0 )) && echo; (( ++s ))
  echo "$ID: stage: TASK-UNPACK"

  if [ -n "$(type -t do_unpack)" ]; then
    set -ex
    cd $W
    do_unpack
    { set +ex; } 2>/dev/null
  else
    echo "W: task not defined: do_unpack"
  fi
fi

#
# stage: TASK-PATCH
#
if (( TPATCH == 1 )); then
  (( s != 0 )) && echo; (( ++s ))
  echo "$ID: stage: TASK-PATCH"

  if [ -n "$(type -t do_patch)" ]; then
    set -ex
    cd $S
    do_patch
    { set +ex; } 2>/dev/null
  else
    echo "W: task not defined: do_patch"
  fi
fi

#
# stage: TASK-CONFIGURE
#
if (( TCONFIGURE == 1 )); then
  (( s != 0 )) && echo; (( ++s ))
  echo "$ID: stage: TASK-CONFIGURE"

  if [ -n "$(type -t do_configure)" ]; then
    set -ex
    cd $S
    do_configure
    { set +ex; } 2>/dev/null
  else
    echo "W: task not defined: do_configure"
  fi
fi

#
# stage: TASK-BUILD
#
if (( TBUILD == 1 )); then
  (( s != 0 )) && echo; (( ++s ))
  echo "$ID: stage: TASK-BUILD"

  if [ -n "$(type -t do_build)" ]; then
    set -ex
    cd $S
    do_build
    { set +ex; } 2>/dev/null
  else
    echo "W: task not defined: do_build"
  fi
fi

#
# stage: TASK-INSTALL
#
if (( TINSTALL == 1 )); then
  (( s != 0 )) && echo; (( ++s ))
  echo "$ID: stage: TASK-INSTALL"

  if [ -n "$(type -t do_install)" ]; then
    set -ex
    cd $S
    do_install
    ls -lh $D
    { set +ex; } 2>/dev/null
  else
    echo "W: task not defined: do_install"
  fi
fi

#
# stage: TASK-MISC
#
if (( TMISC == 1 )); then
  (( s != 0 )) && echo; (( ++s ))
  echo "$ID: stage: TASK-MISC"

  if [ -n "$(type -t do_misc)" ]; then
    set -ex
    cd $S
    do_misc
    { set +ex; } 2>/dev/null
  else
    echo "W: task not defined: do_misc"
  fi
fi

#
# stage: TASK-VERIFY
#
if (( TVERIFY == 1 )); then
  (( s != 0 )) && echo; (( ++s ))
  echo "$ID: stage: TASK-VERIFY"

  if [ -n "$(type -t do_verify)" ]; then
    set -ex
    cd $S
    do_verify
    { set +ex; } 2>/dev/null
  else
    echo "W: task not defined: do_verify"
  fi
fi

#
# stage: TASK-SAVE
#
if (( TSAVE == 1 )); then
  (( s != 0 )) && echo; (( ++s ))
  echo "$ID: stage: TASK-SAVE"

  if [ -n "$(type -t do_save)" ]; then
    set -ex
    cd $S
    do_save
    ls -lh $W
    { set +ex; } 2>/dev/null
  else
    echo "W: task not defined: do_save"
  fi
fi

#
# stage: TASK-PUSH
#
if (( TPUSH == 1 )); then
  (( s != 0 )) && echo; (( ++s ))
  echo "$ID: stage: TASK-PUSH"

  if [ -n "$(type -t do_push)" ]; then
    set -ex
    cd $S
    do_push
    { set +ex; } 2>/dev/null
  else
    echo "W: task not defined: do_push"
  fi
fi

#
# stage: BACKUP
#
if (( BACKUP != 0 )); then
  (( s != 0 )) && echo; (( ++s ))
  echo "$ID: stage: BACKUP"

  if [ ! -d $DDIR ]; then
    set -x
    mkdir -pv $DDIR
    { set +x; } 2>/dev/null
  fi

  F=$DDIR/adev-$(hostname -s)-$(date "+%y%m%d%H%M").tar

  set -x
  cd /usr/local
  tar cf $F etc/adev* bin/adev*
  gzip -f $F
  ls -ogh --time-style=long $F.gz
  { set +x; } 2>/dev/null
fi

#
# stage: BACKUP-LIST
#
if (( BACKUP_LIST != 0 )); then
  (( s != 0 )) && echo; (( ++s ))
  echo "$ID: stage: BACKUP-LIST"

  set -x
  tree --noreport -F -h -C -L 1 $DDIR
  { set +x; } 2>/dev/null
fi
