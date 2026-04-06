FROM ubuntu
RUN apt-get update
RUN apt-get install -y curl iperf3
COPY entrypoint.sh /
ENTRYPOINT ["/entrypoint.sh"]
CMD ["1"]