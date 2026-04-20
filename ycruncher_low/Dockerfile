FROM ubuntu
RUN apt-get update && apt-get install -y python3 linux-tools-generic linux-tools-common sysstat xz-utils pip util-linux numactl
COPY entrypoint.sh /
COPY y-cruncher-v0.8.7.9547-static.tar.xz /
COPY output.py /
ENTRYPOINT ["/entrypoint.sh"]
CMD ["1"]