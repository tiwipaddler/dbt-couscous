{# Pass --vars '{apply_alias_suffix: _yourname}' in dev so developers don't overwrite each other's tables. #}
{% macro generate_alias_name(custom_alias_name=none, node=none) -%}
    {%- set suffix = var('apply_alias_suffix') | trim -%}
    {%- if custom_alias_name -%}
        {{ custom_alias_name | trim }}{{ suffix }}
    {%- elif node.version -%}
        {{ return(node.name ~ "_v" ~ (node.version | replace(".", "_"))) }}
    {%- else -%}
        {{ node.name }}{{ suffix }}
    {%- endif -%}
{%- endmacro %}
