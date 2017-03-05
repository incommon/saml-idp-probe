#!/bin/bash

#######################################################################
# Copyright 2016--2017 Internet2
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#     http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.
#######################################################################

script_version="0.9"
user_agent_string="SAML IdP Probe ${script_version}"

#######################################################################
# help message
#######################################################################

display_help () {
/bin/cat <<- HELP_MSG
	${user_agent_string}

	Given a single identifier, assumed to be an IdP entityID, probe
	the browser-facing SSO endpoints in IdP metadata.

	Usage: ${0##*/} [-hvV] [-b BINDING_URI] [-f MD_PATH] [-t CONNECT_TIME [-m MAX_TIME]] [-r MAX_REDIRS] ID
	
	The script takes one (and only one) identifier on the command
	line. If the identifier is missing, the script immediately
	terminates.
	
	By default, the script probes all browser-facing SSO endpoints
	in IdP metadata. This includes any SSO endpoint with one of the 
	following bindings:
	
	  urn:oasis:names:tc:SAML:2.0:bindings:HTTP-Redirect
	  urn:oasis:names:tc:SAML:2.0:bindings:HTTP-POST
	  urn:oasis:names:tc:SAML:2.0:bindings:HTTP-POST-SimpleSign
	  urn:mace:shibboleth:1.0:profiles:AuthnRequest
	
	The script probes at most one endpoint of each type (since only 
	one SSO endpoint per binding is allowed in metadata).
	
	Options:
	   -h      Display this message
	   -v      Write verbose messages to stdout
	   -V      Trace the HTTP exchange(s) and write the trace output to stdout
	   -b      Probe the endpoint with the given binding only
	   -f      Use the metadata at the given file path
	   -t      Allowed time (in secs) to connect to the host
	   -m      Maximum time (in secs) of a complete probe
	   -r      Maximum number of HTTP redirects followed

	Option -h is mutually exclusive of all other options. Options
	-v and -V are mutually exclusive of each other.
	
	Option -v causes verbose messages to be written to stdout. 
	Option -V traces each HTTP exchange and writes the resulting 
	trace output to stdout. Since trace output is extensive, 
	options -V and -b are often used together.

	Use the -b option to drill down on a single endpoint with a 
	specific binding. The option argument is one of the binding 
	URIs listed above.
	
	The argument of the -f option is the path to a SAML metadata
	file, from which the script obtains IdP metadata as needed. 
	If the -f option is omitted, the script requests IdP metadata 
	just-in-time from a metadata query server as described below
	in the configuration section.
	
	The argument of the -t option is the maximum TCP connect time, 
	that is, the maximum time (in secs) allowed to obtain a TCP 
	connection. If omitted, the maximum TCP connect time defaults 
	to $CONNECT_TIMEOUT_DEFAULT secs.
	
	Note that the TCP connect time includes the time it takes to do 
	a DNS name lookup. Since the latter is unconstrained, it may
	consume all available TCP connect time. Thus the TCP connect 
	time should be kept small (on the order of a few seconds) since 
	larger values will slow this script considerably.

	The argument of the -m option is the maximum total time (in secs)
	allotted to each probe. A reasonable value is a few seconds
	beyond the TCP connect time. Any value less than the TCP connect
	time causes the script to immediately fail. If this option is
	omitted, the script computes a reasonable value based on the
	value of the connect time option.
	
	For best results, the script follows redirects. The argument of
	the -r option is the maximum number of redirects followed. The
	default value of this option is ${MAX_REDIRS_DEFAULT}.
	
	ENVIRONMENT
	
	The required environment variable LIB_DIR specifies a directory 
	containing at least the following library files, which act as 
	helper scripts for ${0##*/}:

	$LIB_FILENAMES
	
	If any of the library files are missing, the script immediately
	fails.
	
	The script requires a temporary directory for logging and so
	forth. An optional environment variable called TMPDIR is used 
	for this purpose. If TMPDIR is not found, the script creates a 
	temporary directory on the fly. For example, the current 
	invocation of the script (the one you issued a moment ago) 
	chose the following temporary directory:
	
	  $TMPDIR
	
	Be sure to check the temporary directory for log files and 
	other verbose output. In particular, a detailed trace of each
	endpoint probe is recorded there, including the HTTP response.
	
	CONFIGURATION
	
	The script reads a file of config parameters. The config file is
	loaded from the following file location:
	
	  $config_file
	
	As a result of reading the config file, the following config 
	parameters are initialized:
	
	  MDQ_BASE_URL=$MDQ_BASE_URL
	  CONNECT_TIMEOUT_DEFAULT=$CONNECT_TIMEOUT_DEFAULT
	  MAX_REDIRS_DEFAULT=$MAX_REDIRS_DEFAULT
	  SAML2_SP_ENTITY_ID=$SAML2_SP_ENTITY_ID
	  SAML2_SP_ACS_URL=$SAML2_SP_ACS_URL
	  SAML2_SP_ACS_BINDING=$SAML2_SP_ACS_BINDING
	  SAML1_SP_ENTITY_ID=$SAML1_SP_ENTITY_ID
	  SAML1_SP_ACS_URL=$SAML1_SP_ACS_URL
	  SAML1_SP_ACS_BINDING=$SAML1_SP_ACS_BINDING
	  
	The MDQ_BASE_URL is the base URL of a metadata query server 
	(i.e., a server that conforms to the Metadata Query Protocol). 
	The base URL is used to construct an MDQ request URL, which the 
	script uses to request entity metadata just-in-time. To use a
	metadata file in the file system, specify the -f option on the
	command line.
	
	The CONNECT_TIMEOUT_DEFAULT is the default maximum TCP connect 
	time. To override the default on the fly, specify the -t option 
	on the command line.
	
	The MAX_REDIRS_DEFAULT is the default maximum number of redirects 
	followed. To override the default on the fly, specify the -r option 
	on the command line.
	
	The three SAML2_SP parameters define a SAML2 SP, that is, an SP
	with one or more SAML2 browser-facing endpoints in metadata. The 
	SAML2 AuthnRequest transmitted to the IdP contains the values of 
	these parameters. Note: An IdP reacts differently to requests 
	from different SPs. Changing the values of these parameters may
	produce different results.
	
	Similarly, the three SAML1_SP parameters define a SAML1 SP, that
	is, an SP with a SAML1 browser-facing endpoint in metadata. (Any
	given SP may support both SAML2 and SAML1, in which case the
	SAML1_SP_ENTITY_ID config parameter may be identical to the
	SAML2_SP_ENTITY_ID parameter.)
	
	Typically the SAML2_SP and SAML1_SP config parameters correspond
	to actual SPs that the IdP trusts, that is, for which the IdP has
	consumed metadata. This is not strictly necessary, however. These 
	config parameters may be intentionally bogus in order to test the 
	resulting IdP response.
	
	STANDARD OUTPUT
	
	By default, the script outputs one line of output for each IdP 
	endpoint probed. (Use the -v option to obtain verbose output 
	or the -V option to trace the HTTP exchanges.) Each line of 
	output has the following space-delimited fields:

	  1. code: a curl error code
	  2. output: a curl output string
	  3. location: the location of an IdP endpoint in metadata
	  4. binding: the binding of an IdP endpoint in metadata
	  5. entityID: the entityID of the IdP
	  6. registrarID: the registrar ID

	  See the curl man page (http://linux.die.net/man/1/curl) for a
	  brief description of possible error codes. 
	  
	  The curl output string has the following format:

	  redirects:9;response:999;dns:9.999;tcp:9.999;ssl:9.999;total:9.999

	  The redirects in the output string are the number of HTTP redirects 
	  followed by this script. The response is the ultimate HTTP response 
	  code (after redirects). If the HTTP exchange does not complete, the 
	  HTTP response will be 000 by convention. The remaining four values 
	  in the output string are times (in secs) computed by curl:

	  dns is the elapsed time up to and including the DNS lookup
	    (curl time_namelookup variable)
	  tcp is the elapsed time up to and including the TCP connection
	    (curl time_connect variable)
	  ssl is the elapsed time up to and including the SSL exchange
	    (curl time_appconnect variable) (only curl 7.19.0 and later)
	  total is the total elapsed time of the probe
	    (curl time_total variable)

	  See the curl man page (curl --write-out option) for detailed 
	  explanations of these timings.
	  
	  The location field is the value of the Location XML attribute of a 
	  browser-facing SSO endpoint in metadata.
	  	
	  The binding field is the value of the Binding XML attribute of a 
	  browser-facing SSO endpoint in metadata.
	  	
	  The entityID is the name of the IdP. An entityID is an arbitrary URI, 
	  as given by the entityID XML attribute on the <md:EntityDescriptor> 
	  element in SAML metadata.

	  The registrarID is the name of the registrar that registered the IdP
	  metadata in the first place. By convention, a registrarID is an
	  arbitrary URI, as given by the registrationAuthority XML attribute
	  on the <mdrpi:RegistrationInfo> extension element in SAML metadata. 
	  Since the latter element is optional in metadata, this field may be 
	  NULL in the output.

	EXAMPLES
	
	  \$ \$BIN_DIR/${0##*/} -h
	  \$ id=https://idp.incommonfederation.org/idp/shibboleth
	  \$ \$BIN_DIR/${0##*/} \$id
	  \$ \$BIN_DIR/${0##*/} -t ${CONNECT_TIMEOUT_DEFAULT} -r ${MAX_REDIRS_DEFAULT} \$id
	  \$ uri=urn:oasis:names:tc:SAML:2.0:bindings:HTTP-POST
	  \$ \$BIN_DIR/${0##*/} -V -b \$uri \$id
	
	Note that the second and third examples above behave identically.
	The last example probes a specific endpoint in IdP metadata, traces
	the HTTP exchanges, and writes the (extensive) trace output to stdout.
HELP_MSG
}

#######################################################################
# Bootstrap
#######################################################################

script_bin=${0%/*}  # equivalent to dirname $0
script_name=${0##*/}  # equivalent to basename $0

# determine the source lib directory
if [ -z "$LIB_DIR" ]; then
	echo "ERROR: $script_name requires env var LIB_DIR" >&2
	exit 2
fi
if [ ! -d "$LIB_DIR" ]; then
	echo "ERROR: $script_name: LIB_DIR does not exist: $LIB_DIR" >&2
	exit 2
fi

# library filenames (always list command_paths first)
LIB_FILENAMES="command_paths.sh
compatible_mktemp.sh
http_tools.sh
md_tools.sh
saml_tools.sh
config_tools.sh"

# source lib files
for lib_filename in $LIB_FILENAMES; do
	lib_file="$LIB_DIR/$lib_filename"
	if [ ! -f "$lib_file" ]; then
		echo "ERROR: $script_name: lib file does not exist: $lib_file" >&2
		exit 2
	fi
	source "$lib_file"
	status_code=$?
	if [ $status_code -ne 0 ]; then
		echo "ERROR: $script_name failed to source lib file ($status_code) $lib_file" >&2
		exit 2
	fi
done

# If env var TMPDIR exists, use it; otherwise 
# create a new TMPDIR and use that instead.
if [ -z "$TMPDIR" ] || [ ! -d "$TMPDIR" ]; then
	# create temporary directory
	TMPDIR="$( make_temp_file -d )"
	if [ ! -d "$TMPDIR" ] ; then
		printf "ERROR: $script_name unable to create temporary dir\n" >&2
		exit 2
	fi
fi

# use TMPDIR directory (remove trailing slash)
tmp_dir="${TMPDIR%%/}/probe_saml_idp_$$"

# every run of this script gets its own subdir
if [ -d "$tmp_dir" ]; then
	echo "ERROR: $script_name: directory already exists: $tmp_dir" >&2
	exit 2
fi

# create temporary subdirectory
/bin/mkdir "$tmp_dir"
status_code=$?
if [ $status_code -ne 0 ]; then
	echo "ERROR: $script_name failed to create tmp dir ($status_code) $tmp_dir" >&2
	exit 2
fi

log_file="$tmp_dir/main_log.txt"

# delayed logging
printf "$script_name using source lib directory: %s\n" "$LIB_DIR" >> "$log_file"
for lib_filename in $LIB_FILENAMES; do
	lib_file="$LIB_DIR/$lib_filename"
	printf "$script_name sourced lib file: %s\n" "$lib_file" >> "$log_file"
done

# default config file
config_file="${script_bin}/.config_saml_idp_probe.sh"

# load config file
load_config -v "$config_file" >> "$log_file"
status_code=$?
if [ $status_code -ne 0 ]; then
	echo "ERROR: $script_name failed to load $config_file" >&2
	exit 2
fi

# validate config parameters
validate_config -v >> "$log_file"
status_code=$?
if [ $status_code -ne 0 ]; then
	echo "ERROR: $script_name failed to verify $config_file" >&2
	exit 2
fi

#######################################################################
# Process command-line options and arguments
#######################################################################

help_mode=false; verbose_mode=false; trace_mode=false; md_file_mode=false
connect_timeout=; max_time=; max_redirs=
while getopts ":hvVt:m:r:f:b:" opt; do
	case $opt in
		h)
			help_mode=true
			;;
		v)
			verbose_mode=true
			trace_mode=false
			;;
		V)
			verbose_mode=false
			trace_mode=true
			;;
		t)
			connect_timeout="$OPTARG"
			;;
		m)
			max_time="$OPTARG"
			;;
		r)
			max_redirs="$OPTARG"
			;;
		f)
			md_file_mode=true
			md_path="$OPTARG"
			;;
		b)
			binding_uri="$OPTARG"
			;;
		\?)
			echo "ERROR: $script_name: Unrecognized option: -$OPTARG" >&2
			exit 2
			;;
		:)
			echo "ERROR: $script_name: Option -$OPTARG requires an argument" >&2
			exit 2
			;;
	esac
done

if $help_mode; then
	display_help
	exit 0
fi

printf "See: %s\n" "$tmp_dir" 

# check mutual consistency of timeout options
if [ -n "$max_time" -a -z "$connect_timeout" ]; then
	echo "ERROR: $script_name: the -m option requires the presence of the -t option" >&2
	exit 2
fi

# use default connect timeout if necessary
[ -z "$connect_timeout" ] && connect_timeout=$CONNECT_TIMEOUT_DEFAULT

# check reasonableness of connect timeout
if [ "$connect_timeout" -le 0 ] ; then
	echo "ERROR: $script_name: connect timeout ($connect_timeout) must be a positive integer" >&2
	exit 2
fi

# compute max time if necessary
[ -z "$max_time" ] && max_time=$(( connect_timeout + 2))

# check reasonableness of max time
if [ "$max_time" -le "$connect_timeout" ]; then
	echo "ERROR: $script_name: max time ($max_time) must be greater than the connect timeout ($connect_timeout)" >&2
	exit 2
fi

# use default max number of redirects if necessary
[ -z "$max_redirs" ] && max_redirs=$MAX_REDIRS_DEFAULT

# check reasonableness of max number of redirects
if [ "$max_redirs" -le 0 ] ; then
	echo "ERROR: $script_name: max number of redirects ($max_redirs) must be a positive integer" >&2
	exit 2
fi

# check the metadata file
if $md_file_mode; then
	if [ -z "$md_path" ]; then
		echo "ERROR: $script_name: option -f requires an argument" >&2
		exit 2
	fi
	if [ ! -f "$md_path" ]; then
		echo "ERROR: $script_name: file does not exist: $md_path" >&2
		exit 2
	fi
fi

if [ -n "$binding_uri" ] && \
   [ "$binding_uri" != "urn:oasis:names:tc:SAML:2.0:bindings:HTTP-Redirect" ] && \
   [ "$binding_uri" != "urn:oasis:names:tc:SAML:2.0:bindings:HTTP-POST" ] && \
   [ "$binding_uri" != "urn:oasis:names:tc:SAML:2.0:bindings:HTTP-POST-SimpleSign" ] && \
   [ "$binding_uri" != "urn:mace:shibboleth:1.0:profiles:AuthnRequest" ]; then
	
	echo "ERROR: $script_name: endpoint binding not supported: $binding_uri" >&2
	exit 2
fi

# determine the entityID
shift $(( OPTIND - 1 ))
if [ $# -ne 1 ]; then
	echo "ERROR: $script_name: wrong number of arguments: $# (1 required)" >&2
	exit 2
fi
if [ -z "$1" ] ; then
	echo "ERROR: $script_name: empty string" >&2
	exit 2
fi
entityID="$1"

if $verbose_mode; then
	printf "$script_name using connect timeout: %d secs\n" $connect_timeout
	printf "$script_name using max time: %d secs\n" $max_time
	printf "$script_name using max redirects: %d\n" $max_redirs
	
	$md_file_mode && printf "$script_name using metadata file: %s\n" $md_path
	[ -n "$binding_uri" ] && printf "$script_name using binding: %s\n" $binding_uri
	
	echo "$script_name using entityID $entityID"
fi

#####################################################################
# Initialization
#####################################################################

# list of binding URIs (SSO endpoints to be probed)
if [ -n "$binding_uri" ]; then
	binding_uris="$binding_uri"
else
	binding_uris="urn:oasis:names:tc:SAML:2.0:bindings:HTTP-Redirect
	urn:oasis:names:tc:SAML:2.0:bindings:HTTP-POST
	urn:oasis:names:tc:SAML:2.0:bindings:HTTP-POST-SimpleSign
	urn:mace:shibboleth:1.0:profiles:AuthnRequest"
fi
printf "$script_name using binding(s): %s\n" "$binding_uris" >> "$log_file"

# for downstream functions with the same options
curl_opts="-t $connect_timeout"
curl_opts="$curl_opts -m $max_time"
curl_opts="$curl_opts -r $max_redirs"
printf "$script_name using curl options: %s\n" "$curl_opts" >> "$log_file"

#####################################################################
# Helper functions
#####################################################################

# depends on:
#   md_tools.sh
#   http_tools.sh
#   extract_entity.xsl
#
get_entity_descriptor () {

	local status_code

	# get entity metadata for this entityID
	if $md_file_mode; then
		entityDescriptor=$( getEntityFromFile -f "$md_path" $entityID )
	else
		entityDescriptor=$( getEntityFromServer -T "$tmp_dir" -u "$MDQ_BASE_URL" $entityID )
	fi
	status_code=$?
	if [ "$status_code" -ne 0 ]; then
		echo "ERROR: $FUNCNAME: unable to obtain metadata for entity: $entityID" >&2
		[ "$status_code" -gt 1 ] && return 3
		return 1
	fi
	
	return 0
}

# depends on:
#   md_tools.sh
#   entity_endpoints_txt.xsl
#   entity_idp_names_txt.xsl
#
parse_entity_descriptor () {

	local status_code
	local names
	
	# short-circuit if this entity is not an IdP
	if ! echo "$entityDescriptor" | $_GREP -Eq '<(md:)?IDPSSODescriptor '; then
		echo "WARNING: $FUNCNAME: entity is not an IdP: $entityID" >&2
		return 1
	fi
	
	# list all the IdP SSO endpoints in the entity descriptor
	endpoints=$( echo "$entityDescriptor" \
		| listEndpoints \
		| filterEndpoints -r IDPSSODescriptor -t SingleSignOnService
	)
	status_code=$?
	if [ "$status_code" -ne 0 ]; then
		echo "ERROR: $FUNCNAME: unable to obtain IdP SSO endpoints for entity: $entityID" >&2
		return 3
	fi

	# every IdP MUST have at least one SSO endpoint
	if [ -z "$endpoints" ]; then
		echo "ERROR: $FUNCNAME: entity has no IdP SSO endpoints: $entityID" >&2
		return 4
	fi

	# extract the IdP names (for logging purposes)
	names=$( echo "$entityDescriptor" | extractIdPNames )
	status_code=$?
	if [ "$status_code" -ne 0 ]; then
		echo "ERROR: $FUNCNAME: unable to obtain IdP names for entity: $entityID" >&2
		return 5
	fi
	
	# IdP mdui:DisplayName
	displayName=$( echo "$names" | $_CUT -f2 )
	[ -z "$displayName" ] && displayName=NULL
	
	# md:OrganizationName is best for metadata registered by InCommon
	# (admittedly, should be using md:OrganizationDisplayName instead)
	orgName=$( echo "$names" | $_CUT -f3 )
	[ -z "$orgName" ] && orgName=NULL
	
	# mdrpi:RegistrationInfo/@registrationAuthority
	registrarID=$( echo "$names" | $_CUT -f5 )
	[ -z "$registrarID" ] && registrarID=NULL
	
	return 0
}

# depends on:
#   md_tools.sh
#
get_sso_endpoint () {

	# compute the endpoint location for this binding
	location=$( echo "$endpoints" \
		| filterEndpoints -b $binding \
		| listEndpointLocations \
		| /usr/bin/head -n 1
	)

	# if there is no endpoint location, skip this binding
	if [ -z "$location" ]; then
		echo "WARNING: $FUNCNAME: entity has no SSO endpoint that supports the ${binding##*:} binding: $entityID" >&2
		return 1
	fi
	
	return 0
}

# depends on:
#   saml_tools.sh
#   http_tools.sh
#
probe_sso_endpoint () {

	local tmp_subdir
	local output
	local status_code

	# create temporary subdirectory if necessary
	tmp_subdir="$tmp_dir/${binding##*:}"
	if [ ! -d "$tmp_subdir" ]; then
		/bin/mkdir "$tmp_subdir"
		status_code=$?
		if [ $status_code -ne 0 ]; then
			echo "ERROR: $FUNCNAME failed to create tmp dir ($status_code) $tmp_subdir" >&2
			return 3
		fi
	fi

	# probe the endpoint
	output=$( probe_saml_idp_endpoint $curl_opts \
		-V "$tmp_subdir/curl_trace.txt" \
		-o "$tmp_subdir/idp_http_response.html" \
		-T "$tmp_subdir" \
		$location $binding SingleSignOnService
	)
	status_code=$?
	if [ "$status_code" -ne 0 ]; then
		echo "ERROR: $FUNCNAME: endpoint probe failed ($status_code): $location" >&2
		return 4
	fi
	
	# sanity check: the location and binding in the output 
	# must match the location and binding in metadata
	
	$trace_mode && /bin/cat "$tmp_subdir/curl_trace.txt"

	echo "$output $entityID $registrarID"
	
	return
}

#####################################################################
# Main processing
#####################################################################

# Given a single entityID, and a variable list of browser-facing 
# HTTP protocol bindings, perform the following sequence of steps:
#
#   1. Get entity metadata
#   2. Parse entity metadata
#   3. For each binding:
#        a. Get the corresponding SSO endpoint from metadata
#        b. If the location exists, probe the SSO endpoint
#
# The loop iterates an indeterminate number of times depending 
# on the list of bindings (which is influenced by command-line 
# options) and the actual endpoints in metadata.
#
# if status_code > 1, a fatal error occurred

# get entity metadata
get_entity_descriptor
status_code=$?
if [ "$status_code" -ne 0 ]; then
	[ "$status_code" -gt 1 ] && exit "$status_code"
	continue
fi

# parse entity metadata
parse_entity_descriptor
status_code=$?
if [ "$status_code" -ne 0 ]; then
	[ "$status_code" -gt 1 ] && exit "$status_code"
	continue
fi
	
printf "$script_name using IdP endpoints:\n%s\n" "$endpoints" >> "$log_file"
printf "$script_name using names: %s %s %s\n" "$displayName" "$orgName" "$registrarID" >> "$log_file"

# iterate over a subset of SSO endpoints
has_no_saml_http_endpoints=true
for binding in $binding_uris; do

	# get the corresponding SSO endpoint from metadata
	get_sso_endpoint
	status_code=$?
	if [ "$status_code" -ne 0 ]; then
		[ "$status_code" -gt 1 ] && exit "$status_code"
		continue
	fi
	has_no_saml_http_endpoints=false
	
	printf "$script_name probing endpoint with Location=\"%s\" and Binding=\"%s\"\n" "$location" "$binding" >> "$log_file"

	# probe the SSO endpoint
	probe_sso_endpoint
	status_code=$?
	if [ "$status_code" -ne 0 ]; then
		[ "$status_code" -gt 1 ] && exit "$status_code"
		continue
	fi
		
done

if $has_no_saml_http_endpoints; then
	echo "WARNING: $script_name: no SAML browser-facing endpoints to probe" >&2
fi

exit 0
