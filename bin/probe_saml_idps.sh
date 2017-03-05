#!/bin/bash

#######################################################################
# Copyright 2015--2017 Internet2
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

	Given a list of identifiers, assumed to be IdP entityIDs, probe 
	one or more browser-facing SSO endpoints in the metadata of each 
	IdP.

	Usage: ${0##*/} [-hvq] [-123] [-f MD_PATH] [-d OUT_DIR] [-t CONNECT_TIME [-m MAX_TIME]] [-r MAX_REDIRS] [ID ...]
	
	The script optionally takes a sequence of identifiers on the command
	line. If none are given, the script takes its input from stdin.
	
	The script iterates over all input identifiers. For each identifier, 
	up to four browser-facing SSO endpoints are probed depending on the
	command-line options. By default, the script probes just one endpoint 
	per IdP:
	
	  urn:oasis:names:tc:SAML:2.0:bindings:HTTP-Redirect
	
	To probe a different set of endpoints per IdP, use an appropriate
	command-line option.
	
	Options:
	   -h      Display this message
	   -v      Write verbose messages to stdout
	   -q      Run quietly (i.e., write no messages to stdout)
	   -1      Probe SAML1 endpoints only
	   -2      Probe SAML2 endpoints only
	   -3      Probe both SAML1 and SAML2 endpoints
	   -f      Use the metadata at the given file path
	   -d      Path to an output directory
	   -t      Time (in secs) to connect to the host
	   -m      Maximum time (in secs) of a complete probe
	   -r      Maximum number of HTTP redirects followed

	Option -h is mutually exclusive of all other options. Options
	-q and -v are mutually exclusive of each other. Options -1,
	-2, and -3 are also mutually exclusive of each other.
	
	By default, the script probes SSO endpoints that support the 
	SAML2 HTTP-Redirect binding only. Use the -2 option to probe 
	all endpoints with one of the following SAML2 bindings:
	
	  urn:oasis:names:tc:SAML:2.0:bindings:HTTP-Redirect
	  urn:oasis:names:tc:SAML:2.0:bindings:HTTP-POST
	  urn:oasis:names:tc:SAML:2.0:bindings:HTTP-POST-SimpleSign

	Alternatively, use the -1 option to probe all endpoints with
	a SAML1 binding:
	
	  urn:mace:shibboleth:1.0:profiles:AuthnRequest
	
	To probe both SAML1 and SAML2 endpoints (up to four endpoints
	per IdP), use the -3 option.
	
	The argument of the -f option is the path to a SAML metadata
	file, from which the script obtains IdP metadata as needed. 
	If the -f option is omitted, the script requests IdP metadata 
	just-in-time from a metadata query server as described below
	in the configuration section.
	
	The argument of the -t option is the maximum TCP connect time, 
	that is, the maximum time (in secs) allotted to obtain a TCP 
	connection. If omitted, the maximum TCP connect time allowed
	defaults to $CONNECT_TIMEOUT_DEFAULT secs.
	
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
	temporary directory on the fly. For example, this invocation 
	of the script (the one you issued a moment ago) chose the 
	following temporary directory:
	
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
	
	By default, the script outputs an abbreviated log to stdout (but 
	this may be suppressed by use of the -q option). A line of 
	standard output has the following space-delimited fields:

	  1. code: a curl exit code
	  2. output: a curl output string
	  3. location: the location of an IdP endpoint in metadata
	  4. entityID: the entityID of the IdP

	  See the curl man page (http://linux.die.net/man/1/curl) for a
	  brief description of possible exit codes. 
	  
	  The curl output string has the following format:

	  redirects:9;response:999;dns:9.999;tcp:9.999;ssl:9.999;total:9.999

	  The redirects in the output string are the number of HTTP redirects 
	  followed by this script. The response is the ultimate HTTP response 
	  code. If the HTTP exchange does not complete, the HTTP response will 
	  be 000 by convention. The remaining four values in the output string 
	  are times (in secs) computed by curl:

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
	  
	  The entityID is the name of the IdP. An entityID is an arbitrary URI, 
	  as given by the entityID XML attribute on the <md:EntityDescriptor> 
	  element in SAML metadata.
	  
	FILES
	
	The script writes a number of output files if (and only if) the 
	-d option is specified on the command line. The output files are 
	written to the given OUT_DIR.

	$IDP_ENDPOINTS_MISSING_LOG_FILENAME
	
	  A list of IdPs that do not expose certain endpoint locations in
	  metadata. By default, all IdPs that lack a SAML2 HTTP-Redirect 
	  endpoint will be listed in this file. Depending on the specified
	  command-line options, other bindings will appear in this file. 
	  For example, if the -1 option is specified on the command line, 
	  all IdPs that lack a SAML1 SSO endpoint will be listed instead.
	  
	  A line in the output file has the following space-delimited fields:

	  1. binding: a SAML binding URI
	  2. entityID: the entityID of the IdP
	  3. registrarID: the registrar ID

	  The binding is one of the following binding URIs:
	  
	    urn:oasis:names:tc:SAML:2.0:bindings:HTTP-Redirect
	    urn:oasis:names:tc:SAML:2.0:bindings:HTTP-POST
	    urn:oasis:names:tc:SAML:2.0:bindings:HTTP-POST-SimpleSign
	    urn:mace:shibboleth:1.0:profiles:AuthnRequest
	  
	  The entityID is the name of the IdP. An entityID is an arbitrary URI, 
	  as given by the entityID XML attribute on the <md:EntityDescriptor> 
	  element in SAML metadata.
	  
	  A particular entityID may appear more than once in this file. For
	  instance, if the -2 option is specified on the command line, any 
	  given IdP may be listed multiple times since the script attempts
	  to probe multiple SAML2 endpoints in that case.

	  The registrarID is the name of the registrar that registered the IdP
	  metadata in the first place. By convention, a registrar ID is an
	  arbitrary URI, as given by the registrationAuthority XML attribute
	  on the <mdrpi:RegistrationInfo> element in SAML metadata. Since the 
	  latter element is optional in metadata, this field may be blank in 
	  the log file (which is why it is always the last field on any
	  output line).

	$IDP_ENDPOINTS_LOG_FILENAME
	
	  A log of each probed endpoint. Each line records the result of the 
	  probe of a single IdP endpoint. A line in the log file has the 
	  following space-delimited fields:

	  1. code: a curl exit code
	  2. output: a curl output string
	  3. location: the location of an IdP endpoint in metadata
	  4. binding: the binding of an IdP endpoint in metadata
	  5. entityID: the entityID of the IdP
	  6. registrarID: the registrar ID

	  The code, output, and location fields are the same as those printed
	  to stdout.
	  
	  The binding field is the value of the Binding XML attribute of a 
	  browser-facing SSO endpoint in metadata.

	  The entityID and the registrarID are the same as in the previous
	  file.

	$IDP_ENDPOINTS_RESPONSIVE_FILENAME
	
	  A list of responsive endpoints suitable for post-processing.
	  By definition, an IdP endpoint is responsive if the curl error
	  code is 0 and the HTTP response code is either 200 or 401. All 
	  other endpoints are categorized as non-responsive.
	  
	  A line in the file has the following tab-delimited fields:
	  
	  1. code: a curl error code
	  2. response: an HTTP response code
	  3. location: the location of an IdP endpoint in metadata
	  4. binding: the binding of an IdP endpoint in metadata
	  5. entityID: the entityID of the IdP
	  6. displayName: the IdP display name
	  7. orgName: the organization name
	  8. registrarID: the registrar ID
	  
	  The code, location, binding, entityID, and registrarID fields are
	  the same as in the previous file.
	  
	  The response field
	  
	  The displayName field is the display name of the IdP. It is the
	  value of the mdui:DisplayName element in metadata.
	  
	  The orgName field is the name of the organization responsible 
	  for the IdP. It is the value of the md:OrganizationName element
	  in metadata.

	$IDP_ENDPOINTS_NOT_RESPONSIVE_FILENAME
	
	  A list of non-responsive endpoints suitable for post-processing.
	  See the definition of responsive endpoint above. Any given
	  endpoint appears in exactly one of these two files.
	  
	  A line in the file has the following tab-delimited fields:
	  
	  1. code: a curl error code
	  2. response: an HTTP response code
	  3. location: the location of an IdP endpoint in metadata
	  4. binding: the binding of an IdP endpoint in metadata
	  5. entityID: the entityID of the IdP
	  6. displayName: the display name of the IdP
	  7. orgName: the name of the organization responsible for the IdP
	  8. registrarID: the registrar ID
	  
	  All fields are exactly the same as in the previous file.

	EXAMPLES
	
	  \$ \$BIN_DIR/${0##*/} -h
	  \$ \$BIN_DIR/${0##*/} \$id1 \$id2 \$id3
	  \$ \$BIN_DIR/${0##*/} -t ${CONNECT_TIMEOUT_DEFAULT} -r ${MAX_REDIRS_DEFAULT} \$id1 \$id2 \$id3
	  \$ \$BIN_DIR/${0##*/} -v -3 \$id1 \$id2 \$id3
	  \$ cat \$id_file | \$BIN_DIR/${0##*/} -f /path/to/md_file.xml -d /path/to/out_dir/

	Note that the second and third examples above behave identically.
	The fourth example probes all SSO endpoints, both SAML1 and SAML2,
	for each IdP. The fifth example takes a list of identifiers on
	standard input, retrieves metadata from a file, and writes its
	output to both stdout and files in the given output directory.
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
tmp_dir="${TMPDIR%%/}/probe_saml_idps_$$"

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

# output filenames
IDP_ENDPOINTS_MISSING_LOG_FILENAME="idp-endpoints-missing-log.txt"
IDP_ENDPOINTS_LOG_FILENAME="idp-endpoints-log.txt"
IDP_ENDPOINTS_RESPONSIVE_FILENAME="idp-endpoints-responsive.txt"
IDP_ENDPOINTS_NOT_RESPONSIVE_FILENAME="idp-endpoints-non-responsive.txt"
ERROR_LOG_FILENAME="error-log.txt"
COMPATIBILITY_SCRIPT_FILENAME="compatibility.sh"

#######################################################################
# Process command-line options and arguments
#######################################################################

help_mode=false; quiet_mode=false; verbose_mode=false
local_opts=; md_file_mode=false
saml1_mode=false; saml2_mode=false
connect_timeout=; max_time=; max_redirs=
while getopts ":hvq123t:m:r:f:d:" opt; do
	case $opt in
		h)
			help_mode=true
			;;
		v)
			quiet_mode=false
			verbose_mode=true
			local_opts="$local_opts -$opt"
			;;
		q)
			quiet_mode=true
			verbose_mode=false
			#local_opts="$local_opts -$opt"
			;;
		1)
			saml1_mode=true
			saml2_mode=false
			;;
		2)
			saml1_mode=false
			saml2_mode=true
			;;
		3)
			saml1_mode=true
			saml2_mode=true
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
		d)
			OUT_DIR="$OPTARG"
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

# redirect stdout to the bit bucket (stderr below)
$quiet_mode && exec 1>/dev/null

# determine the output directory
if [ -z "$OUT_DIR" ]; then
	DO_NOT_PRINT_FILES=true
	$verbose_mode && printf "$script_name not printing output files\n"
	# redirect stderr to the bit bucket
	$quiet_mode && exec 2>/dev/null
else
	DO_NOT_PRINT_FILES=false
	# create the dir if necessary
	if [ -d "$OUT_DIR" ]; then
		$verbose_mode && printf "$script_name using output dir: %s\n" "$OUT_DIR"
	else
		$verbose_mode && printf "$script_name creating output dir: %s\n" "$OUT_DIR"
		/bin/mkdir "$OUT_DIR"
		exit_status=$?
		if [ $exit_status -ne 0 ]; then
			echo "ERROR: $script_name failed to create out dir ($exit_status) $OUT_DIR" >&2
			exit 2
		fi
	fi
	# redirect stderr to a file
	#$quiet_mode && exec 2>"$ERROR_LOG_FILE"
fi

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

if $verbose_mode; then
	printf "$script_name using connect timeout: %d secs\n" $connect_timeout
	printf "$script_name using max time: %d secs\n" $max_time
	printf "$script_name using max redirects: %d\n" $max_redirs
	
	$md_file_mode && printf "$script_name using metadata file: %s\n" $md_path
fi

#####################################################################
# Initialization
#####################################################################

# temp file  TODO: store each response separately?
#HTTP_RESPONSE_FILE="${tmp_dir}/http_response.txt"

# read the input into a temporary file
IN_FILE="${tmp_dir}/tmp_entityids_in_$$.txt"
shift $(( OPTIND - 1 ))
if [ "$#" -gt 0 ]; then
	# read input from the command line
	while (( "$#" )); do
		# copy command-line arg into the temp file
		echo "$1" >> "$IN_FILE"
		shift
	done
else
	# read input from stdin
	/bin/cat - > "$IN_FILE"
fi
$verbose_mode && printf "$script_name processing temp input file: %s\n" "$IN_FILE"

# list of binding URIs (SSO endpoints to be probed)
binding_uris="urn:oasis:names:tc:SAML:2.0:bindings:HTTP-Redirect"
if $saml2_mode && $saml1_mode; then
	binding_uris="urn:oasis:names:tc:SAML:2.0:bindings:HTTP-Redirect
	urn:oasis:names:tc:SAML:2.0:bindings:HTTP-POST
	urn:oasis:names:tc:SAML:2.0:bindings:HTTP-POST-SimpleSign
	urn:mace:shibboleth:1.0:profiles:AuthnRequest"
elif $saml2_mode; then
	binding_uris="urn:oasis:names:tc:SAML:2.0:bindings:HTTP-Redirect
	urn:oasis:names:tc:SAML:2.0:bindings:HTTP-POST
	urn:oasis:names:tc:SAML:2.0:bindings:HTTP-POST-SimpleSign"
elif $saml1_mode; then
	binding_uris="urn:mace:shibboleth:1.0:profiles:AuthnRequest"
fi
printf "$script_name using binding(s): %s\n" "$binding_uris" >> "$log_file"

# for downstream functions with the same options
curl_opts="-t $connect_timeout"
curl_opts="$curl_opts -m $max_time"
curl_opts="$curl_opts -r $max_redirs"
printf "$script_name using curl options: %s\n" "$curl_opts" >> "$log_file"

#####################################################################
# Output functions
#####################################################################

init_out_files () {
	$DO_NOT_PRINT_FILES && return

	# output files
	IDP_ENDPOINTS_MISSING_LOG_FILE="$OUT_DIR/$IDP_ENDPOINTS_MISSING_LOG_FILENAME"
	IDP_ENDPOINTS_LOG_FILE="$OUT_DIR/$IDP_ENDPOINTS_LOG_FILENAME"
	IDP_ENDPOINTS_RESPONSIVE_FILE="$OUT_DIR/$IDP_ENDPOINTS_RESPONSIVE_FILENAME"
	IDP_ENDPOINTS_NOT_RESPONSIVE_FILE="$OUT_DIR/$IDP_ENDPOINTS_NOT_RESPONSIVE_FILENAME"
	ERROR_LOG_FILE="$OUT_DIR/$ERROR_LOG_FILENAME"
	COMPATIBILITY_SCRIPT_FILE="$OUT_DIR/$COMPATIBILITY_SCRIPT_FILENAME"
	
	# clean up from last time if necessary
	/bin/rm -f \
		"$IDP_ENDPOINTS_MISSING_LOG_FILE" \
		"$IDP_ENDPOINTS_LOG_FILE" \
		"$IDP_ENDPOINTS_RESPONSIVE_FILE" \
		"$IDP_ENDPOINTS_NOT_RESPONSIVE_FILE" \
		"$ERROR_LOG_FILE"

	# an empty file is better than no file
	$_TOUCH \
		"$IDP_ENDPOINTS_MISSING_LOG_FILE" \
		"$IDP_ENDPOINTS_LOG_FILE" \
		"$IDP_ENDPOINTS_RESPONSIVE_FILE" \
		"$IDP_ENDPOINTS_NOT_RESPONSIVE_FILE"

	# redirect stderr to a file
	if $quiet_mode; then
		$_TOUCH "$ERROR_LOG_FILE"
		exec 2>"$ERROR_LOG_FILE"
	fi

	# output cross-script compatibility
	$verbose_mode && printf "$script_name writing compatibility file: %s\n" "$COMPATIBILITY_SCRIPT_FILE"
	/bin/cat <<- COMPATIBILITY_SCRIPT > $COMPATIBILITY_SCRIPT_FILE
	# config environment
	MDQ_BASE_URL=$MDQ_BASE_URL
	CONNECT_TIMEOUT_DEFAULT=$CONNECT_TIMEOUT_DEFAULT
	MAX_REDIRS_DEFAULT=$MAX_REDIRS_DEFAULT
	SAML2_SP_ENTITY_ID=$SAML2_SP_ENTITY_ID
	SAML2_SP_ACS_URL=$SAML2_SP_ACS_URL
	SAML2_SP_ACS_BINDING=$SAML2_SP_ACS_BINDING
	SAML1_SP_ENTITY_ID=$SAML1_SP_ENTITY_ID
	SAML1_SP_ACS_URL=$SAML1_SP_ACS_URL
	SAML1_SP_ACS_BINDING=$SAML1_SP_ACS_BINDING
	# command-line parameters
	md_path=$md_path
	connect_timeout=$connect_timeout
	max_time=$max_time
	max_redirs=$max_redirs
	# output files
	IDP_ENDPOINTS_MISSING_LOG_FILE=$IDP_ENDPOINTS_MISSING_LOG_FILE
	IDP_ENDPOINTS_LOG_FILE=$IDP_ENDPOINTS_LOG_FILE
	IDP_ENDPOINTS_RESPONSIVE_FILE=$IDP_ENDPOINTS_RESPONSIVE_FILE
	IDP_ENDPOINTS_NOT_RESPONSIVE_FILE=$IDP_ENDPOINTS_NOT_RESPONSIVE_FILE
	ERROR_LOG_FILE=$ERROR_LOG_FILE
	# temporary output directory
	tmp_dir="$tmp_dir"
COMPATIBILITY_SCRIPT
}

print_idp_endpoint_missing_logfile () {
	$DO_NOT_PRINT_FILES && return

	local binding=$1
	local entityID=$2
	local registrarID=$3

	printf "%s %s %s\n" "$binding" "$entityID" "$registrarID" >> "$IDP_ENDPOINTS_MISSING_LOG_FILE"
}

print_idp_endpoint_logfile () {
	$DO_NOT_PRINT_FILES && return

	local curl_status_code=$1
	local curl_output=$2
	local location=$3
	local binding=$4
	local entityID=$5
	local registrarID=$6

	printf "%s %s %s " "$curl_status_code" "$curl_output" "$location" >> "$IDP_ENDPOINTS_LOG_FILE"
	printf "%s %s %s\n" "$binding" "$entityID" "$registrarID" >> "$IDP_ENDPOINTS_LOG_FILE"
}

print_idp_endpoint_list () {
	$DO_NOT_PRINT_FILES && return
	
	# command-line arguments
	local errorCode
	local responseCode
	local location
	local binding
	local entityID
	local displayName
	local orgName
	local registrarID
	
	# command-line options
	local out_file

	# process command-line options (if any)
	local OPTARG
	local OPTIND
	local opt
	while getopts ":f:" opt; do
		case $opt in
			f)
				out_file="$OPTARG"
				;;
			\?)
				echo "ERROR: $FUNCNAME: Unrecognized option: -$OPTARG" >&2
				return 2
				;;
			:)
				echo "ERROR: $FUNCNAME: Option -$OPTARG requires an argument" >&2
				return 2
				;;
		esac
	done
	
	shift $(( OPTIND - 1 ))
	
	errorCode=$1
	responseCode=$2
	location=$3
	binding=$4
	entityID=$5
	displayName="$6"
	orgName="$7"
	registrarID=$8
	
	printf "%s\t%s\t%s\t%s\t" "$errorCode" "$responseCode" "$location" $binding >> "$out_file"
	printf "%s\t%s\t%s\t%s\n" $entityID "$displayName" "$orgName" $registrarID >> "$out_file"
}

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
		echo "WARNING: $FUNCNAME: entity has no SAML ${binding##*:} endpoint: $entityID" >&2
		# log missing endpoint
		#print_idp_endpoint_list -f "$IDP_ENDPOINTS_MISSING_LOG_FILE" \
		#	"" "" MISSING $binding $entityID "$displayName" "$orgName" $registrarID
		print_idp_endpoint_missing_logfile $binding $entityID $registrarID
		return 1
	fi
	
	return 0
}

# depends on:
#   saml_tools.sh
#   http_tools.sh
#
probe_sso_endpoint () {

	local output
	local status_code
	local curl_error_code
	local curl_output
	local http_response_code

	# probe the endpoint
	output=$( probe_saml_idp_endpoint $curl_opts \
		-T "$tmp_dir" \
		$location $binding SingleSignOnService
	)
	status_code=$?
	if [ "$status_code" -ne 0 ]; then
		echo "ERROR: $FUNCNAME: endpoint probe failed ($status_code): $location" >&2
		return 3
	fi
	
	# sanity check: the location and binding in the output 
	# must match the location and binding in metadata

	# log output
	print_idp_endpoint_logfile $output $entityID $registrarID

	curl_error_code=$( echo "$output" | $_CUT -f1 -d" " )
	curl_output=$( echo "$output" | $_CUT -f2 -d" " )
	http_response_code=$( echo "$curl_output" | $_SED -e 's/^.*;response:\([^;]*\).*$/\1/' )		

	# log endpoints for post-processing
	if echo "$output" | $_GREP -Eq ';response:(200|401);'; then

		print_idp_endpoint_list -f "$IDP_ENDPOINTS_RESPONSIVE_FILE" \
			$curl_error_code $http_response_code $location $binding \
			$entityID "$displayName" "$orgName" $registrarID	
	else
	
		print_idp_endpoint_list -f "$IDP_ENDPOINTS_NOT_RESPONSIVE_FILE" \
			$curl_error_code $http_response_code $location $binding \
			$entityID "$displayName" "$orgName" $registrarID
	fi

	# interactive output
	#printf "%d %d %s %s %s\n" "$curl_error_code" "$http_response_code" "$location" "$entityID" "$registrarID"
	printf "%s %s %s %s\n" $( echo "$output" | $_CUT -f1-3 -d" " ) $entityID
	
	return
}

#####################################################################
# Main processing
#####################################################################

init_out_files

if $verbose_mode; then
	num_entityIDs=$( /bin/cat $IN_FILE | /usr/bin/wc -l )
	printf "$script_name processing %d entityIDs\n" $num_entityIDs
fi

# Given a list of entityIDs, and a variable list of browser-facing 
# HTTP protocol bindings, iterate over each entityID as follows:
#
#   1. Get entity metadata
#   2. Parse entity metadata
#   3. For each binding:
#        a. Get the corresponding SSO endpoint from metadata
#        b. If the location exists, probe the SSO endpoint
#
# The inner loop iterates an indeterminate number of times
# depending on the list of bindings (which is influenced by
# various command-line options) and the actual endpoints in
# metadata.
#
/bin/cat $IN_FILE | while read entityID; do
	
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
	
	# iterate over the SAML2 browser-facing SSO endpoints
	for binding in $binding_uris; do

		# get the corresponding SSO endpoint from metadata
		get_sso_endpoint
		status_code=$?
		if [ "$status_code" -ne 0 ]; then
			[ "$status_code" -gt 1 ] && exit "$status_code"
			continue
		fi
	
		# probe the SSO endpoint
		probe_sso_endpoint
		status_code=$?
		if [ "$status_code" -ne 0 ]; then
			[ "$status_code" -gt 1 ] && exit "$status_code"
			continue
		fi
		
	done
	
done

# status code inherits from while loop child process
exit
