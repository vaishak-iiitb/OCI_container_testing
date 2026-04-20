FROM ubuntu
RUN apt-get update && apt-get install -y gcc gcc-multilib python3 linux-tools-generic linux-tools-common sysstat util-linux numactl
COPY stream.c /
COPY entrypoint.sh /
ENTRYPOINT ["/entrypoint.sh"]
CMD ["1", "runc"]