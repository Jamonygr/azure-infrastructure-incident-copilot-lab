"""Exercise the VM probe without a resolver, certificates or network."""
import sys
import unittest
from pathlib import Path
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "azure"))
import probe  # noqa: E402

HOST = "icarchive42.blob.core.windows.net"
PE = "10.20.2.4"


class ProbeChecks(unittest.TestCase):
    @patch("probe.socket.create_connection")
    @patch("probe.socket.getaddrinfo")
    def test_public_and_mixed_replies_never_dial(self, resolve, connect):
        for answers in [[], ["192.0.2.20"], [PE, "192.0.2.20"]]:
            resolve.return_value = [(2, 1, 0, "", (ip, 443)) for ip in answers]
            self.assertEqual(probe.probe(HOST, PE)["tls"], "skipped")
        connect.assert_not_called()

    @patch("probe.ssl.create_default_context")
    @patch("probe.socket.create_connection")
    @patch("probe.socket.getaddrinfo", return_value=[(2, 1, 0, "", (PE, 443))])
    def test_exact_address_tls_and_certificate_failure(self, _, connect, context):
        self.assertEqual(probe.probe(HOST, PE)["tls"], "passed")
        connect.assert_called_with((PE, 443), timeout=5)
        wrap = context.return_value.wrap_socket
        self.assertEqual(wrap.call_args.kwargs["server_hostname"], HOST)
        wrap.side_effect = probe.ssl.SSLCertVerificationError()
        self.assertEqual(probe.probe(HOST, PE)["tls"], "failed")

    def test_endpoint_outside_lab(self):
        with self.assertRaises(ValueError):
            probe.probe(HOST, "192.0.2.20")


if __name__ == "__main__":
    unittest.main()
