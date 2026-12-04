FROM ruby:4.0.10

WORKDIR /app

RUN apt-get update -qq && \
    apt-get install -y --no-install-recommends \
    build-essential \
    libpq-dev \
    libvips \
    && rm -rf /var/lib/apt/lists/*

RUN groupadd --system --gid 10001 app && \
    useradd --system --uid 10001 --gid app --home-dir /home/app app

COPY --chown=app:app Gemfile Gemfile.lock ./

ARG BUNDLE_WITHOUT=""
ENV BUNDLE_WITHOUT=${BUNDLE_WITHOUT}

RUN bundle install

COPY --chown=app:app . .

RUN mkdir -p /app/log /app/tmp /app/storage /home/app && \
    chown -R app:app /app/log /app/tmp /app/storage /home/app

ENV HOME=/home/app
USER app

RUN RAILS_ENV=production \
    DATABASE_URL=postgresql://build:build@localhost/tcc_app_production \
    CACHE_DATABASE_URL=postgresql://build:build@localhost/tcc_app_production_cache \
    QUEUE_DATABASE_URL=postgresql://build:build@localhost/tcc_app_production_queue \
    CABLE_DATABASE_URL=postgresql://build:build@localhost/tcc_app_production_cable \
    SECRET_KEY_BASE_DUMMY=1 \
    bundle exec rails assets:precompile

EXPOSE 3000

HEALTHCHECK --interval=30s --timeout=5s --start-period=15s --retries=3 \
  CMD ["ruby", "-rnet/http", "-ruri", "-e", "port = Integer(ENV.fetch('PORT', '3000')); response = Net::HTTP.get_response(URI(\"http://127.0.0.1:#{port}/up\")); exit(response.is_a?(Net::HTTPSuccess) ? 0 : 1)"]

ENTRYPOINT ["./bin/docker-entrypoint"]
CMD ["bin/rails", "server", "-b", "0.0.0.0"]
