# shellcheck shell=bash
to() { grep -q "^Hostname: $2-" <<<"$(web shop.example.com "$1")"; }
ok "other paths go to shop" to /anything shop
ok "/cart goes to cart" to /cart cart
ok "/cart/items goes to cart" to /cart/items cart
ok "/cartoons does not go to cart" to /cartoons shop
no "other hosts are not routed" web other.example.com /
finish
