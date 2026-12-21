# Shield

[{{ .Project.Name }}]({{ .Project.URL }}).
{{ .Project.Description }}

- [Prerequisites](#prerequisites)
- [Installing the Chart](#installing-the-chart)
- [Configuration](#configuration)

## Introduction

This chart deploys {{ .Project.App }} as a Deployment on a [Kubernetes](http://kubernetes.io) cluster using the [Helm](https://helm.sh) package manager.

### Prerequisites
{{ range .Prerequisites }}
- {{ . }}
{{- end }}

### Installing the Chart

To install the chart  create a `values.yaml` file. Set your values and decide which features you would like to enable.
```yaml
cluster_config:
  name: <your-cluster-name>

sysdig_endpoint:
  access_key: <your-access-key>
  api_url: <your-api-url>
  collector:
    host: <your-collector-hostname>
    port: <your-collector-port>
```

Then, to install it with the release name `{{ .Release.Name }}`, run:

```console
$ helm upgrade --install --atomic --create-namespace \
    -n {{ .Release.Namespace }} \
    -f values.yaml \
    {{ .Release.Name }} \
    {{ .Repository.Name }}/{{ .Chart.Name }}
```

The chart is also published to the OCI registry `oci://quay.io/sysdig/charts/{{ .Chart.Name }}` (Helm 3.8+):

```console
$ helm upgrade --install --atomic --create-namespace \
    -n {{ .Release.Namespace }} \
    -f values.yaml \
    {{ .Release.Name }} \
    oci://quay.io/sysdig/charts/{{ .Chart.Name }} --version <chart-version>
```

The command deploys {{ .Project.App }} on the Kubernetes cluster in the default configuration. The [configuration](#configuration) section lists the parameters that can be configured during installation.

> **Tip**: List all releases using `helm list`

### Verifying the Chart

The chart is signed with GPG in both the Helm repository and the OCI registry. The signing key fingerprint is `0880B46241745166E54832DF866041E9472C0D1F`. To verify it:

```console
$ curl -fsSL https://charts.sysdig.com/public.gpg | gpg --dearmor > sysdig-keyring.gpg
$ helm pull oci://quay.io/sysdig/charts/{{ .Chart.Name }} --version <chart-version> --verify --keyring sysdig-keyring.gpg
```

The OCI chart is also signed with [cosign](https://docs.sigstore.dev/) keyless signing, starting from version 1.59.5. To verify it:

```console
$ cosign verify quay.io/sysdig/charts/{{ .Chart.Name }}:<chart-version> \
    --certificate-identity https://github.com/sysdiglabs/charts/.github/workflows/release.yaml@refs/heads/main \
    --certificate-oidc-issuer https://token.actions.githubusercontent.com
```

### Uninstalling the Chart

To uninstall/delete the `{{ .Release.Name }}`:

```console
$ helm uninstall {{ .Release.Name }} -n {{ .Release.Namespace }}
```

The command removes all the Kubernetes components associated with the chart and deletes the release.

{{ if .Chart.Values -}}

## Configuration

The following table lists the configurable parameters of the `{{ .Chart.Name }}` chart and their default values.

{{ .Chart.Values }}
{{- end -}}
