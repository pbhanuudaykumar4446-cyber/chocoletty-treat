FROM eclipse-temurin:17-jdk-alpine

WORKDIR /app

COPY ChocolettyServer.java ./
COPY public ./public
COPY assets ./assets
COPY data ./seed_data

RUN mkdir -p build data/uploads && javac -d build ChocolettyServer.java

EXPOSE 8080

CMD ["java", "-cp", "build", "ChocolettyServer"]
