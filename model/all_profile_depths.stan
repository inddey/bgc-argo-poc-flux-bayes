data {
  int<lower=1> N;
  int<lower=1> P;
  int<lower=1> J_float;
  int<lower=1> J_profile;
  vector[N] y;
  matrix[N, P] x;
  array[N] int<lower=1, upper=J_float> float_id;
  array[N] int<lower=1, upper=J_profile> profile_id;
}
parameters {
  vector[P] beta;
  vector[P] gamma;
  vector[J_float] z_float;
  vector[J_profile] z_profile;
  real<lower=0> tau_float;
  real<lower=0> tau_profile;
}
transformed parameters {
  vector[J_float] a_float = tau_float * z_float;
  vector[J_profile] a_profile = tau_profile * z_profile;
}
model {
  beta ~ normal(0, 5);
  gamma ~ normal(0, 2);
  z_float ~ std_normal();
  z_profile ~ std_normal();
  tau_float ~ normal(0, 1);
  tau_profile ~ normal(0, 1);

  for (n in 1:N) {
    y[n] ~ normal(
      x[n] * beta + a_float[float_id[n]] + a_profile[profile_id[n]],
      exp(x[n] * gamma)
    );
  }
}
