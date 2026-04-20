FROM ubuntu
RUN apt-get update
RUN apt-get install -y sysbench
RUN apt-get install -y python3 linux-tools-generic linux-tools-common sysstat
COPY mergeCSV.py /
COPY entrypoint.sh /
ENTRYPOINT ["/entrypoint.sh"]
CMD ["1", "1", "1", "runc"]