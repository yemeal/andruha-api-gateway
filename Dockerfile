# syntax=docker/dockerfile:1
FROM nginx-base AS base
ARG APK_PACKAGES_SHA256
RUN apk upgrade --no-cache \
    && if [ -n "$APK_PACKAGES_SHA256" ]; then \
        apk info -v | LC_ALL=C sort | sha256sum | grep -q "^$APK_PACKAGES_SHA256  -$"; \
    fi

FROM base AS validation

COPY nginx.conf /etc/nginx/nginx.conf
COPY proxy-common.conf /etc/nginx/proxy-common.conf
RUN nginx -t

RUN <<'SH'
set -eu
root=/runtime-root
mkdir -p "$root/tmp" "$root/usr/bin" "$root/lib/apk/db"
chmod 1777 "$root/tmp"

nginx_links=$(ldd /usr/sbin/nginx)
wget_links=$(ldd /bin/busybox)
libraries=$(printf '%s\n' "$nginx_links" "$wget_links" |
    awk '/=> not found/ {bad=1} /=>/ && $3 ~ /^\// {print $3} $1 ~ /^\// {print $1} END {exit bad}')
for file in /usr/sbin/nginx /bin/busybox $libraries; do
    cp -L --parents "$file" "$root"
done
for path in /etc/passwd /etc/group /etc/alpine-release \
    /etc/ssl /usr/share/ca-certificates /var/log/nginx \
    /etc/nginx/nginx.conf /etc/nginx/proxy-common.conf /etc/nginx/mime.types; do
    cp -a --parents "$path" "$root"
done
cp -L --parents /etc/os-release "$root"
ln -s /bin/busybox "$root/usr/bin/wget"

# Include package records for files copied from Alpine.
owners=$(find "$root" \( -type f -o -type l \) -print |
    while IFS= read -r file; do
        apk info --who-owns "${file#"$root"}" 2>/dev/null || true
    done | awk '{print $NF}' | sort -u)
test -n "$owners"
awk -v owners="$owners" '
    BEGIN {
        RS = ""
        ORS = "\n\n"
        split(owners, names, "\n")
        for (i in names) retained[names[i]] = 1
    }
    {
        split($0, fields, "\n")
        for (i in fields) {
            if (fields[i] ~ /^P:/) name = substr(fields[i], 3)
            if (fields[i] ~ /^V:/) version = substr(fields[i], 3)
        }
        if ((name "-" version) in retained) print
    }
' /lib/apk/db/installed > "$root/lib/apk/db/installed"
test -s "$root/lib/apk/db/installed"
SH

FROM scratch AS runtime

COPY --from=validation /runtime-root/ /

USER nginx
STOPSIGNAL SIGQUIT

CMD ["nginx", "-g", "daemon off;"]
