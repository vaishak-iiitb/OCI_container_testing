FROM ubuntu
RUN apt-get update
RUN apt-get install -y python3
RUN apt-get install -y pip
COPY entrypoint.sh /
COPY y-cruncher-v0.8.7.9547-static.tar.xz /
COPY output.py /
ENTRYPOINT [ "/entrypoint.sh" ]
CMD ["1"]