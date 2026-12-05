FROM alpine:3.25
LABEL maintainer="David Personette <dperson@gmail.com>"

# Pinned package versions, kept current by scripts/update-versions.sh
ARG APK_BASH=5.3.9-r2
ARG APK_SAMBA=4.23.10-r0
ARG APK_SHADOW=4.20.4-r1
ARG APK_SUPERVISOR=4.3.0-r1
ARG APK_TZDATA=2026f-r0
ARG APK_WSDD=0.9-r0

# Install samba
RUN apk --no-cache --no-progress upgrade && \
    apk --no-cache --no-progress add "bash=${APK_BASH}" "samba=${APK_SAMBA}" \
        "shadow=${APK_SHADOW}" "supervisor=${APK_SUPERVISOR}" \
        "tzdata=${APK_TZDATA}" "wsdd=${APK_WSDD}" && \
    ln -sf /run/supervisord.conf /etc/supervisord.conf && \
    addgroup -S smb && \
    adduser -S -D -H -h /tmp -s /sbin/nologin -G smb -g 'Samba User' smbuser &&\
    file="/etc/samba/smb.conf" && \
    sed -i 's|^;* *\(log file = \).*|   \1/dev/stdout|' "$file" && \
    sed -i 's|^;* *\(load printers = \).*|   \1no|' "$file" && \
    sed -i 's|^;* *\(printcap name = \).*|   \1/dev/null|' "$file" && \
    sed -i 's|^;* *\(printing = \).*|   \1bsd|' "$file" && \
    sed -i 's|^;* *\(unix password sync = \).*|   \1no|' "$file" && \
    sed -i 's|^;* *\(preserve case = \).*|   \1yes|' "$file" && \
    sed -i 's|^;* *\(short preserve case = \).*|   \1yes|' "$file" && \
    sed -i 's|^;* *\(default case = \).*|   \1lower|' "$file" && \
    sed -i '/Share Definitions/,$d' "$file" && \
    echo '   pam password change = yes' >>"$file" && \
    echo '   map to guest = bad user' >>"$file" && \
    echo '   usershare allow guests = yes' >>"$file" && \
    echo '   create mask = 0664' >>"$file" && \
    echo '   force create mode = 0664' >>"$file" && \
    echo '   directory mask = 0775' >>"$file" && \
    echo '   force directory mode = 0775' >>"$file" && \
    echo '   force user = smbuser' >>"$file" && \
    echo '   force group = smb' >>"$file" && \
    echo '   follow symlinks = yes' >>"$file" && \
    echo '   load printers = no' >>"$file" && \
    echo '   printing = bsd' >>"$file" && \
    echo '   printcap name = /dev/null' >>"$file" && \
    echo '   disable spoolss = yes' >>"$file" && \
    echo '   strict locking = no' >>"$file" && \
    echo '   aio read size = 0' >>"$file" && \
    echo '   aio write size = 0' >>"$file" && \
    echo '   vfs objects = catia fruit recycle streams_xattr' >>"$file" && \
    echo '   recycle:keeptree = yes' >>"$file" && \
    echo '   recycle:maxsize = 0' >>"$file" && \
    echo '   recycle:repository = .deleted' >>"$file" && \
    echo '   recycle:versions = yes' >>"$file" && \
    echo '' >>"$file" && \
    echo '   # Security' >>"$file" && \
    echo '   client ipc max protocol = SMB3' >>"$file" && \
    echo '   client ipc min protocol = SMB2_10' >>"$file" && \
    echo '   client max protocol = SMB3' >>"$file" && \
    echo '   client min protocol = SMB2_10' >>"$file" && \
    echo '   server max protocol = SMB3' >>"$file" && \
    echo '   server min protocol = SMB2_10' >>"$file" && \
    echo '' >>"$file" && \
    echo '   # Time Machine' >>"$file" && \
    echo '   fruit:delete_empty_adfiles = yes' >>"$file" && \
    echo '   fruit:time machine = yes' >>"$file" && \
    echo '   fruit:veto_appledouble = no' >>"$file" && \
    echo '   fruit:wipe_intentionally_left_blank_rfork = yes' >>"$file" && \
    echo '' >>"$file" && \
    rm -rf /tmp/*

COPY samba.sh /usr/bin/

EXPOSE 137/udp 138/udp 139 445 3702/udp 5357

HEALTHCHECK --interval=60s --timeout=15s \
            CMD ["smbclient", "-L", "//localhost", "-U", "%", "-m", "SMB3"]

VOLUME ["/etc", "/var/cache/samba", "/var/lib/samba", "/var/log/samba",\
            "/run/samba"]

ENTRYPOINT ["/usr/bin/samba.sh"]