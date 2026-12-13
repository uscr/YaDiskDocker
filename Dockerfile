FROM ubuntu:26.04
ENV DEBIAN_FRONTEND=noninteractive
# Версию клиента закрепляем: новые выходят молча, а поведение меняется
# (1081 — сертификат GlobalSign R46; 1082 вышел 2026-12-03, дельта-PUT в
# облако он не починил — её отключает disable-delta.sh ниже).
ARG YANDEX_DISK_VERSION=0.1.6.1082

RUN apt update && apt install -y wget gnupg2 && \
    mkdir -m 0755 -p /etc/apt/keyrings/ && wget http://repo.yandex.ru/yandex-disk/YANDEX-DISK-KEY.GPG -O- | gpg --dearmor -o /etc/apt/keyrings/YANDEX-DISK-KEY.gpg && \
    echo "deb [signed-by=/etc/apt/keyrings/YANDEX-DISK-KEY.gpg] http://repo.yandex.ru/yandex-disk/deb/ stable main" | tee /etc/apt/sources.list.d/yandex-disk.list > /dev/null && \
    apt update && apt install -y yandex-disk=${YANDEX_DISK_VERSION} && \
    apt -y clean && rm -rf /var/cache/apt/archives /var/lib/apt/lists/* /etc/apt/keyrings

# Сервер отвечает 500 на дельта-PUT, выключить дельту настройкой нельзя.
# Хэши привязаны к YANDEX_DISK_VERSION: менять вместе, см. disable-delta.sh.
ARG YANDEX_DISK_SHA256=32692872d073f7437cfc7f071cac9ce0cbb668534bb6cca96910f21a32b4c125
ARG YANDEX_DISK_NODELTA_SHA256=1bdb7b2fa55c4af26f00b2045950f046d55217c28349ce659059f02b99880f1b
COPY disable-delta.sh /tmp/disable-delta.sh
RUN bash /tmp/disable-delta.sh ${YANDEX_DISK_SHA256} ${YANDEX_DISK_NODELTA_SHA256} && rm /tmp/disable-delta.sh

RUN mkdir /auth /data /config
COPY config.cfg.default /config.cfg.default
COPY entrypoint.sh /
RUN chmod +x /entrypoint.sh
RUN ln -s /entrypoint.sh /usr/bin/yandexdisk

ENTRYPOINT ["/entrypoint.sh"]
CMD [ "start" ]