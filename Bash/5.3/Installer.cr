class Target < ISM::Software

    def configure
        super

        if option(name: "Pass1")
            runLocalTool(name: "Configure",
                         arguments: "--prefix=/usr                                                  \
                                     --build=#{getLocalToolOutput(name: "ConfigGuess")}                              \
                                     --host=#{targetTriplet}                             \
                                        bash_cv_strtold_broken=no                                       \
                                     --without-bash-malloc",
                         path: inSourceBuildPath)
        else
            runLocalTool(name: "Configure",
                         arguments: "--prefix=/usr                          \
                                     --docdir=/usr/share/doc/#{versionName}  \
                                     --without-bash-malloc                   \
                                        bash_cv_strtold_broken=no               \
                                     --with-installed-readline",
                         path: inSourceBuildPath)
        end
    end

    def build
        super

        runMakeCommand(path: inSourceBuildPath)
    end

    def prepareInstallation
        super

        runMakeCommand( arguments:  "DESTDIR=#{stagedPath} install",
                    path:       inSourceBuildPath)

        if !option(name: "Pass1")
            createDirectory(path: "#{stagedPath}etc/profile.d")
            createDirectory(path: "#{stagedPath}etc/skel/")
            createDirectory(path: "#{stagedPath}root/")

            profileData = <<-CODE
            pathremove () {
                    local IFS=':'
                    local NEWPATH
                    local DIR
                    local PATHVARIABLE=${2:-PATH}
                    for DIR in ${!PATHVARIABLE} ; do
                            if [ "$DIR" != "$1" ] ; then
                            NEWPATH=${NEWPATH:+$NEWPATH:}$DIR
                            fi
                    done
                    export $PATHVARIABLE="$NEWPATH"
            }

            pathprepend () {
                    pathremove $1 $2
                    local PATHVARIABLE=${2:-PATH}
                    export $PATHVARIABLE="$1${!PATHVARIABLE:+:${!PATHVARIABLE}}"
            }

            pathappend () {
                    pathremove $1 $2
                    local PATHVARIABLE=${2:-PATH}
                    export $PATHVARIABLE="${!PATHVARIABLE:+${!PATHVARIABLE}:}$1"
            }

            export -f pathremove pathprepend pathappend

            export PATH=/usr/bin

            if [ ! -L /bin ]; then
                    pathappend /bin
            fi

            if [ $EUID -eq 0 ] ; then
                    pathappend /usr/sbin
                    if [ ! -L /sbin ]; then
                            pathappend /sbin
                    fi
                    unset HISTFILE
            fi

            export HISTSIZE=1000
            export HISTIGNORE="&:[bf]g:exit"

            export XDG_DATA_DIRS=${XDG_DATA_DIRS:-/usr/share/}
            export XDG_CONFIG_DIRS=${XDG_CONFIG_DIRS:-/etc/xdg/}
            export XDG_RUNTIME_DIR=${XDG_RUNTIME_DIR:-/tmp/xdg-$USER}

            export CRYSTAL_WORKERS=$(nproc)

            PS1='\\[\\e[1m\\]\\$\\[\\e[0m\\] \\[\\e[38;5;129;1m\\]\\H\\[\\e[39m\\]|\\[\\e[38;5;203m\\]\\u\\[\\e[0m\\] \\[\\e[38;5;214m\\]${PWD}\\[\\e[0m\\] \\n\\[\\e[38;5;82;1m\\]>\\[\\e[38;5;82m\\]_\\[\\e[0m\\] '

            for script in /etc/profile.d/*.sh ; do
                    if [ -r $script ] ; then
                            . $script
                    fi
            done

            unset script
            CODE
            writeFile(path: "#{stagedPath}etc/profile",data: profileData)

            bashrcData = <<-CODE
            alias ls='ls --color=auto'
            alias grep='grep --color=auto'

            NORMAL="\\[\\e[0m\\]"
            RED="\\[\\e[1;31m\\]"
            GREEN="\\[\\e[1;32m\\]"

            PS1='\\[\\e[1m\\]\\$\\[\\e[0m\\] \\[\\e[38;5;129;1m\\]\\H\\[\\e[39m\\]|\\[\\e[38;5;203m\\]\\u\\[\\e[0m\\] \\[\\e[38;5;214m\\]${PWD}\\[\\e[0m\\] \\n\\[\\e[38;5;82;1m\\]>\\[\\e[38;5;82m\\]_\\[\\e[0m\\] '

            unset RED GREEN NORMAL
            CODE
            writeFile(path: "#{stagedPath}etc/bashrc",data: bashrcData)

            completionData = <<-CODE
            if [ -f /usr/share/bash-completion/bash_completion ]; then

                if [ -n "${BASH_VERSION-}" -a -n "${PS1-}" -a -z "${BASH_COMPLETION_VERSINFO-}" ]; then

                    if [ ${BASH_VERSINFO[0]} -gt 4 ] || \\
                    [ ${BASH_VERSINFO[0]} -eq 4 -a ${BASH_VERSINFO[1]} -ge 1 ]; then
                    [ -r "${XDG_CONFIG_HOME:-$HOME/.config}/bash_completion" ] && \\
                            . "${XDG_CONFIG_HOME:-$HOME/.config}/bash_completion"
                        if shopt -q progcomp && [ -r /usr/share/bash-completion/bash_completion ]; then
                            . /usr/share/bash-completion/bash_completion
                        fi
                    fi
                fi

                else

                if shopt -q progcomp; then
                    for script in /etc/bash_completion.d/* ; do
                        if [ -r $script ] ; then
                            . $script
                        fi
                    done
                fi
            fi
            CODE
            writeFile(path: "#{stagedPath}etc/profile.d/completion.sh",data: completionData)

            dircolorsData = <<-CODE
            if command -v dircolors >/dev/null 2>&1; then
                if [ -f "$HOME/.dircolors" ]; then
                    eval "$(dircolors -b "$HOME/.dircolors")"
                elif [ -f /etc/dircolors ]; then
                    eval "$(dircolors -b /etc/dircolors)"
                else
                    eval "$(dircolors -b)"
                fi
            fi

            alias ls='ls --color=auto'
            alias grep='grep --color=auto'

            NORMAL="\\[\\e[0m\\]"
            RED="\\[\\e[1;31m\\]"
            GREEN="\\[\\e[1;32m\\]"

            PS1='\\[\\e[1m\\]\\$\\[\\e[0m\\] \\[\\e[38;5;129;1m\\]\\H\\[\\e[39m\\]|\\[\\e[38;5;203m\\]\\u\\[\\e[0m\\] \\[\\e[38;5;214m\\]${PWD}\\[\\e[0m\\] \\n\\[\\e[38;5;82;1m\\]>\\[\\e[38;5;82m\\]_\\[\\e[0m\\] '

            unset RED GREEN NORMAL
            CODE
            writeFile(path: "#{stagedPath}etc/bashrc",data: bashrcData)

            completionData = <<-CODE
            if [ -f /usr/share/bash-completion/bash_completion ]; then

                if [ -n "${BASH_VERSION-}" -a -n "${PS1-}" -a -z "${BASH_COMPLETION_VERSINFO-}" ]; then

                    if [ ${BASH_VERSINFO[0]} -gt 4 ] || \\
                    [ ${BASH_VERSINFO[0]} -eq 4 -a ${BASH_VERSINFO[1]} -ge 1 ]; then
                    [ -r "${XDG_CONFIG_HOME:-$HOME/.config}/bash_completion" ] && \\
                            . "${XDG_CONFIG_HOME:-$HOME/.config}/bash_completion"
                        if shopt -q progcomp && [ -r /usr/share/bash-completion/bash_completion ]; then
                            . /usr/share/bash-completion/bash_completion
                        fi
                    fi
                fi

                else

                if shopt -q progcomp; then
                    for script in /etc/bash_completion.d/* ; do
                        if [ -r $script ] ; then
                            . $script
                        fi
                    done
                fi
            fi
            CODE
            writeFile(path: "#{stagedPath}etc/profile.d/completion.sh",data: completionData)

            dircolorsData = <<-CODE
            if [ -f "/etc/dircolors" ] ; then
                eval $(dircolors -b /etc/dircolors)
            fi

            if [ -f "$HOME/.dircolors" ] ; then
                eval $(dircolors -b $HOME/.dircolors)
            fi

            alias ls='ls --color=auto'
            alias grep='grep --color=auto'
            CODE
            writeFile(path: "#{stagedPath}etc/profile.d/dircolors.sh",data: dircolorsData)

            extrapathData = <<-CODE
            if [ -d /usr/local/lib/pkgconfig ] ; then
                pathappend /usr/local/lib/pkgconfig PKG_CONFIG_PATH
            fi
            if [ -d /usr/local/bin ]; then
                pathprepend /usr/local/bin
            fi
            if [ -d /usr/local/sbin -a $EUID -eq 0 ]; then
                pathprepend /usr/local/sbin
            fi

            if [ -d /usr/local/share ]; then
                pathprepend /usr/local/share XDG_DATA_DIRS
            fi

            pathappend /usr/share/man  MANPATH
            pathappend /usr/share/info INFOPATH
            CODE
            writeFile(path: "#{stagedPath}etc/profile.d/extrapath.sh",data: extrapathData)

            readlineData = <<-CODE
            if [ -z "$INPUTRC" -a ! -f "$HOME/.inputrc" ] ; then
                INPUTRC=/etc/inputrc
            fi
            export INPUTRC
            CODE
            writeFile(path: "#{stagedPath}etc/profile.d/readline.sh",data: readlineData)

            umaskData = <<-CODE
            if [ "$(id -gn)" = "$(id -un)" -a $EUID -gt 99 ] ; then
                umask 002
            else
                umask 022
            fi
            CODE
            writeFile(path: "#{stagedPath}etc/profile.d/umask.sh",data: umaskData)

            i18nData = <<-CODE
            if [ -r /etc/locale.conf ]; then
                while IFS='=' read -r key value; do
                    if [ "$key" = LANG ] && [ -n "$value" ]; then
                        export LANG="$value"
                    fi
                done < /etc/locale.conf
                unset key value
            fi
            CODE
            writeFile(path: "#{stagedPath}etc/profile.d/i18n.sh",data: i18nData)

            skelBashrcData = <<-CODE
            if [ -f "/etc/bashrc" ] ; then
                source /etc/bashrc
            fi

            CODE
            writeFile(path: "#{stagedPath}etc/skel/.bashrc",data: skelBashrcData)

            writeFile(path: "#{stagedPath}root/.bashrc",data: skelBashrcData)

            skelBashProfileData = <<-CODE
            if [ -f "$HOME/.bashrc" ] ; then
                source $HOME/.bashrc
            fi

            if [ -d "$HOME/bin" ] ; then
                pathprepend $HOME/bin
            fi
            CODE
            writeFile(path: "#{stagedPath}etc/skel/.bash_profile",data: skelBashProfileData)
            writeFile(path: "#{stagedPath}root/.bash_profile",data: skelBashProfileData)

            skelBashLogoutData = <<-CODE
            # Personal calls on logout.
            CODE
            writeFile(path: "#{stagedPath}etc/skel/.bash_logout",data: skelBashLogoutData)
            writeFile(path: "#{stagedPath}root/.bash_logout",data: skelBashLogoutData)

            inputrcData = <<-CODE
            # Allow the command prompt to wrap to the next line
            set horizontal-scroll-mode Off

            # Enable 8-bit input
            set meta-flag On
            set input-meta On

            # Turns off 8th bit stripping
            set convert-meta Off

            # Keep the 8th bit for display
            set output-meta On

            # none, visible or audible
            set bell-style none

            # All of the following map the escape sequence of the value contained in the 1st argument to the readline specific functions
            "\\eOd": backward-word
            "\\eOc": forward-word

            # for linux console
            "\\e[1~": beginning-of-line
            "\\e[4~": end-of-line
            "\\e[5~": beginning-of-history
            "\\e[6~": end-of-history
            "\\e[3~": delete-char
            "\\e[2~": quoted-insert

            # for xterm
            "\\eOH": beginning-of-line
            "\\eOF": end-of-line

            # for Konsole
            "\\e[H": beginning-of-line
            "\\e[F": end-of-line
            CODE
            writeFile(path: "#{stagedPath}etc/inputrc",data: inputrcData)

            issueData = <<-CODE
            \\n (\\s \\m \\r) \\t
            CODE
            writeFile(path: "#{stagedPath}etc/issue",data: issueData)
        end

        createSymlink(   target: "bash",
                    path:   "#{stagedPath}usr/bin/sh",
                    type:   :symbolicLinkByOverwrite)
    end

end
