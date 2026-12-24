/* PharmaSuite bridge to the browser's native WebAuthn API. No signing or secret storage in JavaScript. */
(() => {
  let operation;
  const decode = text => Uint8Array.from(atob(text.replace(/-/g, '+').replace(/_/g, '/')), c => c.charCodeAt(0));
  const encode = bytes => btoa(String.fromCharCode(...new Uint8Array(bytes))).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '');
  const cancel = () => { operation?.abort(); operation = undefined; };
  const options = (input, create) => {
    const source = JSON.parse(input);
    const key = source.publicKey;
    const api = globalThis.PublicKeyCredential;
    if (create && api?.parseCreationOptionsFromJSON) return {...source, publicKey: api.parseCreationOptionsFromJSON(key)};
    if (!create && api?.parseRequestOptionsFromJSON) return {...source, publicKey: api.parseRequestOptionsFromJSON(key)};
    key.challenge = decode(key.challenge);
    if (create) key.user.id = decode(key.user.id);
    for (const name of ['excludeCredentials', 'allowCredentials']) {
      if (key[name]) key[name] = key[name].map(c => ({...c, id: decode(c.id)}));
    }
    return source;
  };
  async function ceremony(input, create) {
    cancel();
    const controller = operation = new AbortController();
    try {
      const request = {...options(input, create), signal: controller.signal};
      const credential = await navigator.credentials[create ? 'create' : 'get'](request);
      if (!credential) throw new DOMException('Cancelled', 'NotAllowedError');
      const response = credential.response;
      const result = {id: credential.id, rawId: encode(credential.rawId), type: credential.type,
        response: {clientDataJSON: encode(response.clientDataJSON)},
        clientExtensionResults: credential.getClientExtensionResults()};
      if (create) {
        result.response.attestationObject = encode(response.attestationObject);
        result.response.transports = response.getTransports?.() ?? [];
      } else {
        result.response.authenticatorData = encode(response.authenticatorData);
        result.response.signature = encode(response.signature);
        result.response.userHandle = response.userHandle ? encode(response.userHandle) : null;
      }
      return JSON.stringify(result);
    } catch (error) {
      throw JSON.stringify({code: ['NotAllowedError', 'AbortError'].includes(error.name) ? 'cancelled' : 'passkey-error',
        message: 'Device verification could not be completed.', details: ''});
    } finally { if (operation === controller) operation = undefined; }
  }
  globalThis.PasskeyAuthenticator = Object.freeze({init() {},
    register: input => ceremony(input, true), login: input => ceremony(input, false),
    cancelCurrentAuthenticatorOperation: cancel,
    hasPasskeySupport: () => !!(globalThis.isSecureContext && globalThis.PublicKeyCredential && navigator.credentials),
    isUserVerifyingPlatformAuthenticatorAvailable: () => globalThis.PublicKeyCredential?.isUserVerifyingPlatformAuthenticatorAvailable?.() ?? Promise.resolve(false),
    isConditionalMediationAvailable: () => globalThis.PublicKeyCredential?.isConditionalMediationAvailable?.() ?? Promise.resolve(false)
  });
})();
